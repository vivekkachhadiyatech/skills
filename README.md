# System Design Skills

A Claude Code plugin: **24 architecture skills** that help you design software systems — grounded in a bundled knowledge base distilled from [ByteByteGo/system-design-101](https://github.com/ByteByteGoHq/system-design-101) and benchmarked for real, measured value.

Two layers:

- **Task skills (9)** — fire on *design / creation* intent and walk you through a decision, forcing implementation-level concreteness (real DB constraints, state machines, exact configs — not vague prose).
- **Reference skills (15)** — fire on *lookup / explain* intent and answer from the audited domain docs.

---

## Repository structure

```
system-design-skills/               ← repo root = the plugin & marketplace
├── .claude-plugin/
│   ├── plugin.json                 ← plugin manifest
│   └── marketplace.json            ← marketplace listing (source ".")
├── skills/                         ← CANONICAL, self-contained skill set
│   ├── knowledge/                  ← shared reference docs (15 domains + INDEX)
│   │   ├── INDEX.md
│   │   ├── api-web-development.md
│   │   └── … (15 domain docs)
│   ├── design-an-api/SKILL.md      ← task skill
│   ├── choose-a-datastore/SKILL.md
│   ├── … (9 task skills)
│   ├── api-web-development/SKILL.md ← reference skill
│   └── … (15 reference skills)
├── .claude/
│   └── skills → ../skills          ← symlink; local auto-load, zero drift
├── evals/                          ← benchmark evidence (with/without-skill runs)
└── README.md
```

**One source of truth: `skills/`.** The `.claude/skills` symlink means this repo's own Claude Code sessions auto-load the canonical set — edit `skills/`, changes are live (run `/reload-skills`). Nothing is duplicated.

`skills/` is **self-contained and relocatable**: every skill references the knowledge base as `../knowledge/<doc>.md`, and `knowledge/` lives inside `skills/`, so the whole folder can be copied or symlinked anywhere and paths still resolve.

---

## Install (in another project)

```
/plugin marketplace add /Users/vivek/Projects/personal/skills
/plugin install system-design-skills@system-design-marketplace
```

Start a session in the target project — skills auto-trigger on matching intent (verified: a plain *"design the API for X"* prompt auto-invokes `design-an-api`).

---

## Task skills — use these to *build* something

Verb-named. Each is a decision procedure + a **"Make it concrete"** requirement that turns "we check X" into "the DB rejects not-X".

| Skill | Fires when you're… | Produces |
|-------|--------------------|----------|
| **design-an-api** | designing/building a new API or endpoint set | protocol choice (REST/gRPC/GraphQL/SOAP), URL shape, pagination, versioning, idempotency, status codes, gateway vs LB, auth |
| **choose-a-datastore** | picking a database/storage for a service | DB model, consistency stance (CAP/PACELC, ACID vs BASE), sharding & replication plan, cache/object-store fit |
| **scale-a-system** | scaling for high load / traffic growth | ordered playbook — measure → index/pool → cache/CDN → replicas → shard → queues, each with trigger + tradeoff |
| **make-it-resilient** | adding fault-tolerance / HA | timeouts, backoff+jitter retries, circuit breakers, idempotency, distributed locks, failover, DR (RTO/RPO) |
| **secure-the-system** | designing auth / securing a system | auth mechanism (session/JWT/OAuth2/SSO), TLS, encryption, RBAC/ABAC permission model, secret handling |
| **design-a-payment-flow** | designing a payment / money-movement flow | rail choice (card/ACH/UPI/wallet), idempotency/no-double-charge, reconciliation, double-entry ledger, PSP webhooks |
| **choose-deployment-strategy** | picking a release strategy | blue-green / canary / rolling / recreate / A-B, matched to a Kubernetes rollout + CI/CD stage |
| **apply-a-reference-architecture** | reusing a proven real-world design | matches your problem to how Netflix/Uber/Discord/Gmail/etc. solved it — and what transfers vs what doesn't |
| **system-design-blueprint** | starting a full design from scratch / interview | end-to-end walk: requirements → API → data model → scale → reliability → tradeoffs; **orchestrates the skills above** |

`system-design-blueprint` is the entry point for greenfield designs; it cross-links the other task skills at the step where each applies.

---

## Reference skills — use these to *look up / explain* a concept

Thin wrappers that read their `knowledge/<domain>.md` and answer from it (the docs flag source anomalies inline).

| Skill | Covers |
|-------|--------|
| **api-web-development** | HTTP/1-3, REST/gRPC/GraphQL/SOAP, load balancers, API gateways, reverse proxies, polling/SSE/WebSocket, URLs, ports, status codes |
| **database-and-storage** | sharding, replication, CAP/ACID, isolation levels, B-tree vs LSM, Kafka/message queues, consistent hashing, CDC |
| **caching-performance** | Redis, CDN, cache strategies & eviction, Elasticsearch/ELK, latency numbers, web performance metrics |
| **cloud-distributed-systems** | scalability strategies, resiliency patterns, AWS Lambda, unique-ID generators, idempotency, 12-factor, IaC, distributed locks, messaging |
| **security** | auth (cookie/session/JWT/SSO/OAuth2), HTTPS/TLS handshake, encryption, digital signatures, permission systems, VPN, SSH, 2FA |
| **real-world-case-studies** | Netflix, Uber, Twitter, Discord, Airbnb, TikTok, Figma, Reddit, Slack, Stack Overflow, YouTube, Disney Hotstar |
| **software-architecture** | microservices best practices, DDD, design patterns, MVC/MVP/MVVM/VIPER, orchestration vs choreography, tradeoffs |
| **software-development** | garbage collection, load-balancing algorithms, OOP, programming paradigms, concurrency vs parallelism, data structures, endianness |
| **devops-cicd** | Kubernetes, Docker, deployment strategies, Terraform, CI/CD pipelines, observability, DevOps vs SRE |
| **payment-and-fintech** | VISA/ACH/UPI/SWIFT flows, Apple/Google Pay, reconciliation, double-payment avoidance, wallets, FX |
| **devtools-productivity** | Git internals & merge-vs-rebase, Linux commands/permissions/filesystem, diagram-as-code, shipping to prod, CPU usage |
| **how-it-works** | designing Gmail, Google Docs, Google Maps, stock exchange, chat, notifications, live streaming, search, proximity, quadtree, S3 |
| **computer-fundamentals** | OSI model, DNS, TCP vs UDP, paging vs segmentation, IPv4 vs IPv6, deadlock, process vs thread, SQL execution order |
| **ai-machine-learning** | how ChatGPT works, AI agents, data pipelines, open-source AI stack, DeepSeek, key data terms, Pandas |
| **technical-interviews** | SQL joins, request lifecycle (type google.com), the system-design interview framework, study materials |

---

## How triggering works (why the two layers don't collide)

Both layers touch the same domains, so triggering is split by **verb** in the descriptions:

- **Design phrasing** (*"design / choose / scale / secure X"*) → the **task** skill.
- **Lookup phrasing** (*"explain / how does / what is X"*) → the **reference** skill.

Each task skill also names the matching reference skill for lookups, and vice-versa, so Claude routes cleanly. (Verified: *"what is a canary deployment"* → `devops-cicd` reference; *"canary or blue-green?"* → `choose-deployment-strategy`.)

---

## Benchmark results (proven, not assumed)

All 9 task skills were benchmarked **with-skill vs without-skill** on realistic prompts, graded by independent agents:

- **Zero regressions** across every skill.
- On a frontier model, correctness **ties** the base model — but the skill adds **1.5–3× named enforcers** (real DB constraints, state machines, exact configs, keyspace math), turning a correct sketch into a buildable spec.
- Examples: `design-a-payment-flow` 18/18 assertions, enforcers **17 vs 10.5**; `design-an-api` 15/15, enforcers **18 vs 10**.
- **Auto-triggering verified live** — a natural design prompt auto-invokes the right skill.
- Reference skills: tie on correctness, add doc-grounded specifics (e.g. auto-applying a flagged OAuth-flow correction).

Evidence lives in `evals/` (per-skill with/without runs + grades).

---

## Adding a new skill

The layout is built for this. To add one:

1. **Create the directory** under `skills/` (discovery is flat — one level, no sub-grouping):
   ```
   skills/<skill-name>/SKILL.md
   ```
2. **Write the frontmatter** — the `description` is the trigger. Follow the verb split:
   - **Task skill** → description leads with creation intent + concrete trigger examples + a `Do NOT use for … (use the <domain> reference skill)` boundary.
   - **Reference skill** → description leads with *"Use when explaining or looking up …"*.
3. **Reference the knowledge base** as `../knowledge/<doc>.md` (never an absolute path — keeps `skills/` relocatable). Add a new `skills/knowledge/<domain>.md` if it's a new domain.
4. **Task skills**: include the shared **"Make it concrete"** section (copy it from any existing task skill) — it's what makes the output buildable.
5. `/reload-skills` (or restart the session) — the symlink means it's live immediately.
6. Optionally benchmark it: see any `evals/<skill>-workspace/` for the with-skill vs without-skill + grader pattern.

**Task skill template:**
```markdown
---
name: <verb-noun>
description: "Use when a user is <creating X> and needs a decision — not just a concept explained. Triggers on: <concrete phrasings>. Fires even for one sub-decision (e.g. \"<example>\"). Do NOT use for explaining <domain> in the abstract (use the <domain> reference skill)."
---
# <Title>
## When to use / when not to
## Inputs to gather first
## Decision procedure       ← options + criteria/tradeoffs, grounded in ../knowledge/<doc>.md
## Make it concrete — don't stop at prose   ← copy from an existing task skill
## Checklist
## Common pitfalls
## Deeper reference          ← "Read ../knowledge/<doc>.md"
## Output
```

---

## Local development

`.claude/skills` is a **symlink** to `skills/`, so this repo auto-loads its own skills with no copying. Edit under `skills/`, run `/reload-skills`, done. If your environment doesn't follow symlinked skill dirs, replace the symlink with a copy and re-sync after edits.

---

## Design Suite Phase 0 — Foundation Plugins

**Design Suite** is a modular system for design quality gates, reference corpora, and design-system synthesis — built on three foundation plugins that ship deterministic WCAG validation, multi-source retrieval, and token-driven design artifacts.

| Plugin | What it does | Verify with |
|--------|-------------|-------------|
| **quality-gate** | Deterministic WCAG contrast validation + lint + Lighthouse audits, callable and exit-code-driven. No self-attestation; always delegates to upstream CLI. | `plugins/design/quality-gate/scripts/dmd.sh` (pins `@google/design.md@0.3.0`) |
| **design-references** | Grows a tagged corpus of design references (7-axis metadata: domain, tool, tier, motion, FX, scale, taste) and retrieves multi-source shortlists for context. | `plugins/design/design-references/evals/` — seed corpus of 15 entries |
| **design-systems** | Emits synthesized DESIGN.md artifacts with OKLCH tokens (4-layer: brand base → theme override → component tuning → instance deploy) and validates via quality-gate call. | `plugins/design/design-systems/evals/` — fintech DESIGN.md that clears quality-gate exit 0 |

All three include **skills** (user-facing tasks + reference docs) and **evals** (fidelity guards verifying cross-plugin determinism contracts). See the **v2 master spec** ([`docs/superpowers/specs/2026-07-19-design-suite-master-v2.md`](docs/superpowers/specs/2026-07-19-design-suite-master-v2.md)) for the full design and Phase 1 roadmap (visual-critique → ui-design → orchestrator, absorbing v2's ui-ux-build/ui-ux-review).

---

## Second plugin: UI/UX Studio

**`ui-ux-studio/`** is a second plugin in this repo — two skills for UI/UX work, grounded in a curated taste + rubric knowledge base:

| Skill | What it does |
|-------|-------------|
| **ui-ux-build** | Reference-grounded UI builder. Turns a vibe or spec into a polished UI: maps intent → picks a visual reference → applies craft rules → emits markup. Anti-boring guardrail prevents generic output. |
| **ui-ux-review** | Multi-input UI/UX auditor. Accepts a URL, screenshot, code, or description → runs it against a rubric → returns a prioritized fix table with severity, location, and fix for each finding. Supports `--fix` to apply fixes. |

See [`ui-ux-studio/README.md`](ui-ux-studio/README.md) for install, knowledge base, and eval evidence.

---

## License

Skill code: your choice. Bundled knowledge-base content is derived from ByteByteGo/system-design-101 under **CC BY-NC-ND 4.0** — non-commercial, no derivatives of that source content.
