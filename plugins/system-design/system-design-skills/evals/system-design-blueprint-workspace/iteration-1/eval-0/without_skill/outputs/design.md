# URL Shortener (bit.ly clone) — System Design

## 1. Requirements

### Functional
- **Shorten**: given a long URL, return a short URL (`https://sho.rt/aX9bK2`).
- **Redirect**: hitting the short URL 301/302-redirects to the long URL.
- **Custom alias** (optional): user picks the slug, e.g. `sho.rt/my-launch`.
- **Expiration** (optional): link dies after a TTL.
- Analytics (click counts) — nice-to-have, out of the hot path.

### Non-functional
- **Read-heavy**: redirects vastly outnumber creates (~100:1).
- **Low latency**: redirect must be single-digit ms.
- **High availability**: a dead redirect is worse than a slightly stale one. Favor A over C (a redirect can tolerate a few seconds of staleness).
- **Not easily guessable / enumerable** (for private-ish links).
- Links effectively permanent (default no expiry).

### Scale estimates (worked, not hand-waved)
- Assume **100M new URLs/day** → ~1160 writes/sec, ~3500/sec peak.
- Read:write 100:1 → **~116K redirects/sec**, ~350K/sec peak.
- Storage: 100M/day × 365 × 5 years ≈ **1.8×10¹¹ URLs**. At ~500 bytes/row ≈ **~90 TB** over 5 years. Sharding is not optional at this size.
- **Keyspace**: base62 (`[a-zA-Z0-9]`). 62⁷ ≈ 3.5×10¹² — 7 chars comfortably covers 5 years with room to spare. Start at **7 chars**.

## 2. API

```
POST /api/v1/shorten
  body: { longUrl, customAlias?, ttlSeconds? }
  201:  { shortUrl, key, expiresAt? }
  409:  alias taken

GET /{key}
  302 Location: <longUrl>     # cache-friendly, lets us change targets & count clicks
  404 if unknown/expired

DELETE /api/v1/links/{key}    # owner only
```

- Create is authenticated (API key / user token) for rate-limiting and abuse control.
- Redirect is anonymous.
- **301 vs 302**: use **302 (temporary)**. 301 is cached by browsers forever → you lose click analytics and can never repoint/expire a link. The tiny latency win from 301 isn't worth losing control. (`ponytail: 302 by default; offer 301 only for links the owner marks immutable.`)

## 3. Data model + datastore

One table, keyed by the short key:

```
links
  key         VARCHAR(7)  PRIMARY KEY   -- the base62 slug
  long_url    TEXT NOT NULL
  owner_id    BIGINT
  created_at  TIMESTAMP
  expires_at  TIMESTAMP NULL
```

**Datastore choice: key-value / wide-column store** (DynamoDB or Cassandra), *not* a relational DB.
- Access pattern is a pure point lookup by primary key — no joins, no range scans, no transactions. That's exactly what a KV store is fastest at.
- It's ~90 TB and needs horizontal sharding out of the box; Dynamo/Cassandra shard on the partition key (`key`) natively via consistent hashing.
- Writes are simple single-row puts; no relational integrity to maintain.
- Postgres would work at small scale but forces you to bolt on sharding yourself once you outgrow one box. Skip that.

Analytics (clicks) go to a **separate** pipeline (append events to Kafka → aggregate offline). Never increment a counter on the read path.

## 4. Core flows

### Encode (generate the key) — the one real design decision

Three options, pick based on whether you need custom aliases and dedup:

1. **Hash the URL** (MD5/SHA → base62, take first 7 chars). Deterministic (same URL → same key, free dedup) but *collisions*: on collision, append a salt and rehash. Downside: collision checks are extra reads.

2. **Random 7-char base62**, write with a "put-if-absent" conditional. Retry on the rare collision. Simple, no coordination — good default, but no dedup.

3. **Counter + base62-encode the counter** (chosen for high write volume). A global monotonic ID → base62. No collisions ever, no read-before-write. The trick is the counter without a bottleneck:
   - Use a **distributed ID generator** (Snowflake-style) or a **ranged token service**: each app server checks out a block of 1M IDs from ZooKeeper/a counter table, hands them out locally, checks out the next block when empty. Coordination happens once per million writes.
   - Sequential IDs are **enumerable** → base62-encode, then optionally XOR/permute with a fixed secret (a bijective scramble) so keys look random but stay collision-free.

**Chosen: option 3 (ranged counter + scrambled base62).** Guarantees uniqueness with zero read-before-write on the hot create path, and scales writes linearly. Custom aliases are handled separately with a conditional put into the same table (409 if the key exists).

```
shorten(longUrl):
  if customAlias: put-if-absent(alias, longUrl) else 409
  id  = id_generator.next()          # from local pre-fetched block
  key = scramble(base62_encode(id))
  put(key, longUrl, ttl)             # single write, no collision check
  return key
```

### Redirect (the hot path)

```
GET /{key}:
  url = cache.get(key)               # Redis, LRU
  if miss:
    url = db.get(key)                # KV point lookup
    if not url or expired: 404
    cache.set(key, url, ttl)
  return 302 Location: url
```

- ~90%+ cache hit rate (heavy access skew: a small % of links get most traffic). Most redirects never touch the DB.

## 5. Scaling

- **Stateless app tier** behind a load balancer → scale redirect servers horizontally. No session state, trivial to add nodes.
- **CDN / edge cache**: because redirects are just `key → 302 Location`, cache them at the edge with a short TTL. Kills most traffic before it reaches origin. (Bounded TTL so repointed/expired links recover.)
- **Cache tier**: Redis cluster, sharded by key. This absorbs the 100:1 read skew. Sized to hold the hot working set, not all 90 TB.
- **DB sharding**: partition on `key` (consistent hashing). Reads and writes both spread evenly because keys are effectively random. No hot shard.
- **Read replicas** per shard for the cache-miss reads.
- **Geo**: read replicas + edge caches near users; writes can stay in one region (creates are rare and latency-insensitive).

## 6. Reliability

- **Cache miss ≠ outage**: DB is the source of truth; cache is pure acceleration. Losing Redis degrades latency, not correctness.
- **DB replication** (multi-AZ, quorum reads/writes on Cassandra, or Dynamo global tables) — survive node/AZ loss.
- **ID generator HA**: pre-fetched blocks mean app servers keep minting keys even if the coordinator is briefly down (they burn through their local block). This is the key reliability win of ranged counters over per-write coordination.
- **Idempotent creates**: dedup by request-id or by hashing (URL, owner) so a client retry doesn't mint two keys.
- **Rate limiting** on create to blunt abuse/spam-link flooding.
- **Expiry**: lazy — check `expires_at` on read and 404; a background sweeper reclaims dead rows. No cron precision needed.

## 7. Key tradeoffs

| Decision | Chose | Gave up |
|---|---|---|
| Redirect code | 302 | 301's browser-cache latency win — kept analytics + repointing |
| Key generation | Ranged counter + scramble | Hash-based free dedup — got zero read-before-write |
| Datastore | KV/wide-column | SQL flexibility (joins/txns) we don't need — got native sharding |
| Consistency | AP (stale-tolerant) | Strong consistency — a redirect can be seconds stale |
| Analytics | Off-path (async) | Real-time counts — kept the read path a pure cache lookup |

**The one thing that makes or breaks this**: keeping the redirect path a single cache lookup and moving *everything else* (analytics, dedup, ID coordination, expiry) off it.
