# How It Works — System Design Walkthroughs

Deep-dive designs of 17 real systems from ByteByteGo's system-design-101: components, data flow, and reusable patterns for a developer designing each. Diagram details are pixel-read from the source architecture images where they add substance beyond the prose.

## Concept index (17 systems)

1. Simple chat app with Redis pub/sub
2. Gmail / email system design
3. Google Maps
4. Stock exchange
5. Push notifications (FCM)
6. AirTags / Find My
7. Street View blurring (faces & plates)
8. Search engines
9. Chat application (WhatsApp/Messenger/Discord)
10. Internationalization (i18n)
11. Email delivery (protocols)
12. Google Docs
13. Live streaming
14. Experiment (A/B) platform
15. Proximity service (geohash)
16. Quadtree
17. Amazon S3 upload

---

## 1. Simple chat app with Redis pub/sub

**Problem / what it does.** Real-time 1-to-many chat room using Redis as both the message bus (pub/sub) and the store (SortedSet for history, member lists).

**Design (source + diagram).**
- Client ↔ pub-sub server over a **WebSocket** (steps 1–2 on connect).
- The pub-sub server holds **multiple Redis connections**: one for writes/publishes (update data models, publish to a topic), others dedicated to **subscribing/listening** to topics. (Redis blocks a connection while in subscribe mode, hence the split.)
- On join: fetch **member list + historical messages** from Redis, then publish to the `member_add` topic so existing participants see the newcomer.
- On send: append message to a Redis **SortedSet via `zadd`** (scored by arrival time → naturally ordered history), then publish to the `messages` topic; subscribers (other clients' pub-sub connections) pick it up and push over their WebSockets.

**Key techniques / reusable patterns.** Separate publish vs. subscribe Redis connections. SortedSet keyed by timestamp = ordered, range-queryable message log. Topic-per-event-type (`member_add`, `messages`). Fan-out delivery is Redis's problem, not yours.

Diagram: https://assets.bytebytego.com/diagrams/0314-redis-chat.jpg

---

## 2. Gmail — email system design

**Problem / what it does.** What happens when Alice (Outlook) emails Bob (Gmail): cross-provider store-and-forward mail.

**Design (source).**
1. Alice's client → her Outlook mail server via **SMTP** (send).
2. Outlook server does a **DNS MX lookup** (not drawn) to find Gmail's SMTP server, then relays the message to it via **SMTP** (server-to-server).
3. Gmail server **stores** the email and makes it available to Bob.
4. Bob's Gmail client **fetches** new mail via **IMAP/POP** on login.

**Key techniques / reusable patterns.** SMTP is push (send/relay); IMAP/POP is pull (retrieve). DNS MX records are the address-resolution layer for mail. Store-and-forward: sender's server owns delivery to the recipient's server, recipient's server owns storage until pickup.

Diagram: https://assets.bytebytego.com/diagrams/0184-email.jpg

---

## 3. Google Maps

**Problem / what it does.** Serve maps, live location, and routing at billion-DAU scale. Broken into three components: **Location Service, Map Rendering, Navigation Service.**

**Design (source + diagram).** Mobile user → **Load Balancer** → fans to Navigation Service and Location Service. Separately, the client **downloads static tiles directly from a CDN** backed by object storage (S3-like), bypassing the app servers.
- **Location Service** — records user location updates (sent every few seconds). Backed by a **User Location DB**. Feeds: detect new/closed roads, improve map accuracy, live traffic input.
- **Map Rendering** — world projected to a huge 2D image, sliced into static **tiles** pre-rendered at multiple **zoom levels**; served from nearest CDN edge. Client composes the viewport from tiles; pan/zoom just loads more tiles.
- **Navigation Service** — routes A→B. Calls (a) **Geocoding Service** (address → lat/long, backed by **Geocoding DB**) and (b) **Route Planner** backed by a **Road Segment DB**, which in sequence: computes **top-K shortest paths**, estimates ETA per path from current + historical traffic, then ranks by time and user filters (e.g. avoid tolls).

**Key techniques / reusable patterns.** Serve static content (tiles) from CDN/object storage, never from app servers. Pre-compute at multiple resolutions (zoom pyramid). Separate DBs per concern (location vs. geocoding vs. road segments). Routing = candidate generation (top-K) then ranking.

Diagram: https://assets.bytebytego.com/diagrams/0207-google-maps.png

---

## 4. Stock exchange

**Problem / what it does.** Trace an order through a low-latency matching system. Three flows with different latency needs: **trading flow (critical path, strict latency)**, **market data flow**, **reporting flow**.

**Design (source + diagram, steps 1–14 critical path).**
1. Client places order via **Broker** (Robinhood, Goldman, etc.) web/mobile app.
2. Broker → **Exchange**.
3. Order enters via **Client Gateway** — gatekeeping: input validation, rate limiting, auth, normalization → forwards to Order Manager.
4–5. **Order Manager** runs **risk checks** against rules from the **(Aggregated) Risk Manager**.
6. Order Manager checks the **Wallet** for sufficient funds.
7–9. Order → **Sequencer** → **Matching Engine** (holds the **Order Book**). On a match the engine emits **two executions** (buy side + sell side). Both orders and executions are **sequenced** so replay is deterministic.
10–14. Executions flow back through Sequencer → Order Manager → Client Gateway → Broker → client.
- **Market data flow (M1–M3):** Matching Engine → **Market Data Publisher** → **Data Service** → broker (candlestick chart, order book). Off the critical path.
- **Reporting flow (R1–R2):** Order Manager → **Reporter** → **DB** (orders, executions). Off the critical path.

**Key techniques / reusable patterns.** Sequencer before the matching engine → deterministic replay/recovery. Split critical path (latency-bound) from market-data and reporting (throughput/durability-bound). Gateway does all cross-cutting concerns (auth, rate limit, validation) so the core stays lean. Risk + wallet checks before matching.

Diagram: https://assets.bytebytego.com/diagrams/0344-stock-exchange.png

---

## 5. Push notifications (Firebase Cloud Messaging)

**Problem / what it does.** Reliably compose, queue, route push notifications cross-platform via a unified API between app servers (senders) and client apps (receivers).

**Design (source + diagram).**
1–2. On first launch the client registers with **FCM** using **Sender ID, API Key, App ID**; FCM returns a **Registration Token** (a.k.a. Instance ID) that must accompany every notification to that device.
3. Client sends the Registration Token to the **App Server**, which caches it. Store tokens **with timestamps** and prune stale ones (token set grows unbounded otherwise).
4. Two send paths: (4.1) compose in the **Notifications Console GUI**, or (4.2) send from the **App Server** via **Firebase Admin SDK** or **Firebase HTTP API**.
5. FCM receives messages; **queues in a Message Store** if the target device is offline.
6. FCM forwards to **platform-level transport**: **Android Transport Layer**, **iOS/Apple Push Notification**, or **Web Push**.
7. Transport routes to the device; client displays per the config sent by the app server.

**Key techniques / reusable patterns.** Per-device token as the routing key. Store-and-forward queue for offline devices. Abstract platform differences behind one transport layer. Token lifecycle management (timestamp + prune) is a real operational cost.

Diagram: https://assets.bytebytego.com/diagrams/0309-push-notifiction.jpg

---

## 6. AirTags / Find My

**Problem / what it does.** Locate a lost item that has no GPS or cellular — using the crowd of nearby Apple devices as a distributed sensor network.

**Design (source).**
- Each AirTag emits a **secure Bluetooth signal**.
- Any nearby Apple device in the **Find My network** that detects it **anonymously and securely relays the AirTag's location to iCloud**.
- The owner opens the **Find My app** to see the approximate location on a map.

**Key techniques / reusable patterns.** Crowdsourced sensing: cheap, battery-only tags piggyback on other people's connected devices for backhaul. Anonymized, encrypted relay preserves privacy of both finder and owner. **Limitation:** accuracy/freshness degrades where few Apple devices are present.

Diagram: https://assets.bytebytego.com/diagrams/0216-how-airtag-works.png

---

## 7. Street View blurring (faces & license plates)

**Problem / what it does.** Automatically detect and blur sensitive objects (faces, plates) in Street View imagery. Interview-style ML system, three pipelines: **Data, Blurring, Serving.**

**Design (source + diagram).**
- **Data pipeline (steps 1–4).** Annotated dataset (objects marked with **bounding boxes**; metadata per image includes location lat/long, pitch/yaw/roll, timestamp) → **Preprocessing** (normalize/scale) → **Augmentation** → **Preprocessed Dataset**.
- Dataset trains a **Machine Learning Model** — a **2-stage network** (diagram: stage 1 = convolutional layers → feature map → Region Proposal Network → candidate regions; stage 2 = classifier → object classes). This is a Faster-R-CNN-style detector.
- **Blurring pipeline (steps 7–10).** Raw Street View images → Preprocessing → object detection (uses the trained model) → **Blurring Service** blurs sensitive objects → blurred images stored in an **object store**.
- **Serving pipeline (step 11).** User → **Fetching Service** → blurred images from object store.

**Key techniques / reusable patterns.** Classic offline-train / online-serve split. Two-stage detector (region proposal then classify). Blur is a batch/pre-processing step so serving is a cheap read from object storage. Bounding-box annotations + augmentation as the training-data backbone.

Diagram: https://assets.bytebytego.com/diagrams/0347-street-view-blurring-system.png

---

## 8. Search engines

**Problem / what it does.** Crawl the web, index it, and serve ranked results. Three core processes: **Crawling, Indexing, Serving.**

**Design (source + diagram).**
- **Crawling subsystem.** **Crawler** starts from seed URLs, follows links; stores fetched pages in a **Page Repository**; a **Scheduler** and a **URL frontier** ("urls") govern what to fetch next. (Diagram shows crawler ↔ page repository ↔ scheduler ↔ urls as a loop off `www`.)
- **Indexing pipeline (the "Indexer" in the diagram).** Page repository → **Parser** → **Canonicalization / dedup** → **Feature extraction** → **Spam detection** → **Lang / region** classification → **various classifiers** → **indexed pages**. The prose summarizes this as extracting keywords, content type, freshness, language, and classification signals.
- **Serving.** User query → **Query Engine** (query analysis: keywords, synonyms, intent/context) → **Retrieval** (match query terms against the index) → **Ranking**, which also consumes **user signals from logs** → ranked results.

**Key techniques / reusable patterns.** Frontier + scheduler decouples discovery from fetching. Indexing is a multi-stage cleaning pipeline (dedup, spam, language) before ranking ever sees a doc. Ranking blends content relevance with behavioral signals (click logs). Retrieval (recall) then ranking (precision).

Diagram: https://assets.bytebytego.com/diagrams/0103-how-do-search-engines-work.png

---

## 9. Chat application (WhatsApp / Messenger / Discord)

**Problem / what it does.** Simplified 1-to-1 chat with presence, ordering, persistence, and online/offline delivery. Two flows: **Login/Presence** and **Messaging.**

**Design (source + diagram).**
- Clients connect through an **HTTP Gateway** (login) and a **WebSocket Gateway** (real-time).
- **Login/Presence flow.** Alice logs in (WebSocket established). **Presence Service** receives it, updates presence in a **Presence Data** store, and **fans out** the status change to Alice's friends.
- **Messaging flow.**
  1–2. Alice sends a message → routed to **Chat Service A**.
  3–4. Chat Service A → **Sequencing Service** (generates a unique/ordered message ID) → persisted to the **message store**. Diagram shows storage tiered: **Chat Msg (Hot Data)** → **Chat History (Cold Data)**.
  5. Message → **Message Sync** queue to reach Bob's chat service.
  6. Message Sync checks **Bob's presence**: if **online** → **Chat Service B**; if **offline** → **Push Notification Server** → Bob's device.
  7–8. If online, pushed to Bob over his **WebSocket**.

**Key techniques / reusable patterns.** Sequencing service = global message ordering + dedup ID. Presence check gates online (WebSocket) vs. offline (push) delivery. Hot/cold data tiering for message history. Separate HTTP (control) and WebSocket (data) gateways. Presence fan-out to the social graph.

Diagram: https://assets.bytebytego.com/diagrams/0134-chat-app.jpeg

---

## 10. Internationalization (i18n)

**Problem / what it does.** Localize an e-commerce site for many countries: language, layout, time, currency, and legal/accounting.

**Design (source).**
- **Language.** Externalize **all text** into a separate system (no strings in source, no string concatenation, no text baked into graphics). Use complete sentences, avoid dynamic text assembly. Localize display of business data (e.g. currencies).
- **Layout.** Reserve space — text length varies across languages; plan for line wrap and truncation; keep button labels short; adapt numerals, dates, timestamps, addresses.
- **Time zone.** **Separate timestamp storage from display.** Store **UTC** in DB and backend; render in the user's **local time zone** on the frontend.
- **Currency.** Distinguish **displayed** currencies from **settlement** currency; a **foreign-exchange service** quotes prices.
- **Company entity & accounting.** Per-country legal entities under different regulations → support **multiple bookkeeping methods**, company-level treasury management, and extractable business logic for regional usage habits.

**Key techniques / reusable patterns.** Text-in-resource-bundles (never in code). UTC-in-storage / local-in-display is the universal time rule. Split display vs. settlement currency. Design for text expansion in layout from day one.

Diagram: https://assets.bytebytego.com/diagrams/0235-internationalization.jpeg

---

## 11. Email delivery (protocols / agents)

**Problem / what it does.** The agent-and-protocol view of email, framed as physical mail (mailbox → postal office relay → recipient mailbox).

**Design (source).**
- Sender pushes email to the **Sender Mail Server** using an **MUA** (Mail User Agent — Outlook, Gmail). Analogous to dropping a postcard in a mailbox.
- **MTA** (Mail Transmission Agent) **relays** the email between servers via **SMTP**. Analogous to postal offices relaying mail.
- The **Receiver Mail Server** receives it; an **MDA** (Mail Delivery Agent) stores it into the **Mailbox**.
- Receiver retrieves via their **MUA** using **POP3/IMAP**.

**Key techniques / reusable patterns.** MUA (compose/read) / MTA (relay, SMTP) / MDA (deliver-to-mailbox) is the canonical agent breakdown. SMTP for transport between servers; POP3/IMAP for retrieval. Same store-and-forward model as physical mail. (Companion to system #2.)

Diagram: https://assets.bytebytego.com/diagrams/0185-email-deliver.png

---

## 12. Google Docs

**Problem / what it does.** Real-time collaborative document editing with concurrent conflict resolution.

**Design (source + diagram).**
1. Clients send **document editing operations** to the **WebSocket Server**.
2. WebSocket Server handles real-time comms.
3. Operations are persisted to a **Message Queue**.
4. **File Operation Server** consumes ops from the queue, uses a **Cache** (diagram step 4), and generates **transformed operations** using collaboration algorithms.
5. Three data stores: **file metadata**, **file content**, **operations** (op log).

**Conflict resolution algorithms.** Operational Transformation (**OT**) — what Google Docs uses; Differential Synchronization (**DS**); Conflict-free Replicated Data Types (**CRDT**) — active research area.

**Key techniques / reusable patterns.** Model edits as **operations**, not full-document saves → enables transformation/merge and an audit/replay log. Message queue decouples ingest from transformation. Separate stores for metadata / content / op-log. OT vs. CRDT is the core design decision for concurrent editing.

Diagram: https://assets.bytebytego.com/diagrams/0206-google-doc.png

---

## 13. Live streaming

**Problem / what it does.** Deliver live video to millions with only seconds of latency (YouTube Live, TikTok, Twitch).

**Design (source + diagram).**
1. **Video Capture** — mic + camera → sent to server (diagram: ingest over **RTMP/SRT**).
2–4. **Server** pipeline: **Streaming Server** → **Segmentation** (split into ~seconds-long segments so each downloads fast) → **Video Compression & Encoding** (e.g. H.264; separate background/elements to shrink size). To support many devices/networks, produce **multiple bitrates** = **Adaptive Bitrate Streaming**. (Prose orders it compress→segment→stream; diagram orders it stream-server→segment→encode — either way all three happen server-side.)
5. Segments pushed to **CDN edge servers** (delivery over **HLS/DASH**) so nearby viewers stream with low latency.
6. **View devices** decode/decompress and play in a **video player**.
7–8. Optionally, encoded data → **storage server** for **replay/download** later.

**Protocols.** **RTMP** (ingest; from Flash origins). **HLS** (needs H.264/H.265; Apple accepts only HLS). **DASH** (not on Apple). Both HLS and DASH do adaptive bitrate. Video conferencing (Skype) uses **RTC** for lower latency.

**Key techniques / reusable patterns.** Segment + encode at multiple bitrates → adaptive playback. RTMP/SRT for ingest, HLS/DASH for delivery (ingest and delivery protocols differ). CDN edge fan-out is what makes millions of concurrent viewers feasible. Segmentation is why "live" is seconds-latent, not zero.

Diagram: https://assets.bytebytego.com/diagrams/0260-live-streaming-updated.png

---

## 14. Experiment (A/B testing) platform

**Problem / what it does.** Run trustworthy online controlled experiments. Architecture (from *Trustworthy Online Controlled Experiments*) has **4 high-level components.**

**Design (source).**
- **Experiment definition, setup & management** via a **UI**; stored in the **experiment system configuration**.
- **Experiment deployment** to **server- and client-side** — covers **variant assignment** and **parameterization**.
- **Experiment instrumentation** — capture the events/metrics needed to evaluate.
- **Experiment analysis** — compute results and significance.

**Key techniques / reusable patterns.** Config-driven experiments (define in UI, store as config, deploy to both tiers). Variant assignment + parameterization as a first-class deployment concern. Instrumentation and analysis are distinct stages — you can't analyze what you didn't instrument.

Diagram: https://assets.bytebytego.com/diagrams/0189-experiment-framework.jpg

---

## 15. Proximity service (geohash)

**Problem / what it does.** Return nearby restaurants (Yelp / Google Maps) given a location + radius, without scanning every row.

**Design (source + diagram).**
- Two services behind a **Load Balancer**:
  - **Business Service** (`/businesses/{id}`) — add/delete/update restaurant info; customers view details. Handles **writes** to the **Primary** DB.
  - **Location-Based Service / LBS** (`/search/nearby`) — given radius + location, return nearby restaurants. Serves **reads** from **read replicas**.
- **DB cluster:** single **Primary** takes writes (from Business Service), replicated to **multiple Replicas** that LBS reads from (read-heavy scaling).
- **Geohash indexing.** Naïvely storing lat/long forces distance calc against every row. Instead: recursively divide the planet into quadrants along the prime meridian and equator, encoding each with bits (lat [-90,0]=0, [0,90]=1; long [-180,0]=0, [0,180]=1), alternating longitude/latitude bits at each subdivision. Nearby search becomes a **prefix query**: `SELECT * FROM geohash_index WHERE geohash LIKE '01%'`.
- **Limitation.** Uneven density — a downtown grid holds many restaurants, an ocean grid none — so more advanced schemes exist (see quadtree, #16).

**Key techniques / reusable patterns.** Encode 2D space into a 1D string so proximity = shared prefix = an indexable `LIKE` query. Read replicas for read-heavy geo queries, single primary for writes. Split read (LBS) and write (Business) services by their DB access pattern.

Diagram: https://assets.bytebytego.com/diagrams/0306-proximity-service-design.jpg

---

## 16. Quadtree

**Problem / what it does.** Alternative to geohash for nearby-business search that adapts to uneven density.

**Design (source + diagram).**
- A quadtree partitions 2D space by **recursively subdividing into 4 quadrants** (NW/NE/SW/SE) until each grid meets a criterion — here, **no leaf holds more than 100 businesses**. Diagram shows root = whole world map, subdividing NW/NE/SW/SE down through many layers to **leaf nodes** holding the actual businesses.
- **In-memory data structure, not a database.** It lives **on each LBS server**, **built at server start-up**.
- **Query:** search from the root, traverse to the **leaf containing the search origin**. If that leaf has 100 businesses, return it; otherwise pull businesses from **neighboring leaves** until enough are gathered.
- **Operational cost.** Building the tree for ~200M businesses takes **minutes** at start-up, during which the server **can't serve traffic**. Mitigate with **incremental rollout** — update a small subset of servers at a time to avoid a service brownout.

**Key techniques / reusable patterns.** Density-adaptive partitioning (deep where dense, shallow where sparse) — fixes geohash's uneven-density weakness. In-memory index rebuilt at boot → treat start-up as unavailable and roll out incrementally. Neighbor-borrowing to satisfy a result-count target.

Diagram: https://assets.bytebytego.com/diagrams/0311-quadtree.jpg

---

## 17. Amazon S3 upload

**Problem / what it does.** What happens when you create a bucket and upload an object. Core split: **immutable object data** vs. **mutable metadata**, stored separately.

**Design (source + diagram).**
- **Terms.** *Bucket* = logical, globally-unique container (holds only metadata). *Object* = data (payload) + metadata; path like `/bucket-to-share/script.txt`. Object **data is immutable**; **metadata is mutable** (ID, bucket name, object name, version ID, expiration, access control).
- **Components:** clients → **Load Balancer** → **API Service**; **Identity & Access Management (IAM)**; **Metadata Store** (Metadata Service + Metadata DB); **Data Store** (multiple **Data Service + Storage Node** pairs, one **Primary** replicated to **Secondaries**).
- **Flow.**
  1. Client `HTTP PUT` to create bucket `bucket-to-share` → API Service.
  2. API Service → **IAM** to verify auth + WRITE permission.
  3. API Service → **Metadata Store** creates the bucket entry → success to client.
  4. Client `HTTP PUT` to create object `script.txt`.
  5. API Service verifies identity + WRITE permission on the bucket.
  6. API Service sends the PUT payload to the **Data Store**, which persists it and returns the object's **UUID**.
  7. API Service → **Metadata Store** creates the object entry (object_id=UUID, bucket_id, object_name, …).

**Key techniques / reusable patterns.** Separate the immutable data plane (blob storage, replicated primary→secondary) from the mutable metadata plane (queryable DB). Content-addressed by UUID; metadata carries the name→UUID mapping. Auth check (IAM) on every mutating call. LB → stateless API service → back-end stores is the generic object-storage shape.

Diagram: https://assets.bytebytego.com/diagrams/0169-design-s3.jpg

---

## Sources (17 files, matches list count)

1. build-a-simple-chat-application.md
2. design-gmail.md
3. design-google-maps.md
4. design-stock-exchange.md
5. how-are-notifications-pushed-to-our-phones-or-pcs.md
6. how-do-airtags-work.md
7. how-do-googleapple-maps-blur-license-plates-and-human-faces-on-street-view.md
8. how-do-search-engines-work.md
9. how-do-we-design-a-chat-application-like-whatsapp-facebook-messenger-or-discord.md
10. how-do-we-design-a-system-for-internationalization.md
11. how-is-email-delivered.md
12. how-to-design-google-docs.md
13. live-streaming-explained.md
14. possible-experiment-platform-architecture.md
15. proximity-service.md
16. quadtree.md
17. what-happens-when-you-upload-a-file-to-amazon-s3.md
