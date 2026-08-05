# Skills Marketplace

A Claude Code **plugin marketplace** — 15 installable plugins across two families:

- **Design Suite (14 plugins)** — a modular system that produces genuinely premium, *non-templated* UI, scroll-motion, and real-time 3D. Every plugin is reference-grounded and gated by an adversarial build → score → refine loop where **nothing self-grades**: contrast/a11y come from a deterministic gate, scoring from an independent critic.
- **System Design Skills (1 plugin, 24 skills)** — architecture decision + reference skills grounded in a benchmarked knowledge base distilled from [ByteByteGo/system-design-101](https://github.com/ByteByteGoHq/system-design-101).

You **install these directly from GitHub** — no cloning, no copying files. Add the marketplace once, then install any plugin by name.

---

## Install (directly from GitHub — nothing to download)

In any Claude Code session, add this repo as a marketplace, then install what you need:

```
/plugin marketplace add vivekkachhadiyatech/skills
```

That registers the marketplace **`skills-marketplace`**. Now install plugins:

```
# The design-suite entry point (routes to everything else):
/plugin install orchestrator@skills-marketplace

# Or install any individual plugin:
/plugin install ui-design@skills-marketplace
/plugin install quality-gate@skills-marketplace
/plugin install system-design-skills@skills-marketplace
```

Skills auto-trigger on matching intent once installed — e.g. *"design a premium landing page"* routes through the design suite; *"design the API for X"* fires `design-an-api`. Manage with `/plugin` (list, enable, disable, remove).

> The `owner/repo` shorthand resolves to `github.com/vivekkachhadiyatech/skills`. If the repo is private, you need read access on the machine running Claude Code. You can also pass a full URL to `/plugin marketplace add`.

**Recommended starting sets**

| You want to… | Install |
|---|---|
| Design/build UI the "right" way (gated, reference-blended) | `orchestrator` (pulls the build + gate + critique chain) |
| Just a deterministic contrast/a11y gate | `quality-gate` |
| Premium scroll-motion / 3D landing pages | `interactive-landing-page` (+ `interaction-motion`, `quality-gate`) |
| Architecture / system-design help | `system-design-skills` |

---

## Design Suite — 14 plugins

A pipeline, not a pile. `orchestrator` is the front door: it gates the request, routes to the right builder, and forces an independent score+refine loop so quality is never self-attested. The builders call the graders (`quality-gate`, `visual-critique`) rather than grading themselves.

| Plugin | Skills | What it does |
|--------|--------|--------------|
| **orchestrator** | `orchestrate` | Design-suite entry point. Zero-assumption gate → scans project design context → routes (build / audit / design-system) → enforces the adversarial build→score→refine loop → persists decisions to `system.md`. Start here. |
| **ui-design** | `ui-design` | Reference-blended UI build (component or full page). Classifies genre (product UI vs marketing), retrieves ≥2 references, synthesizes a novel blend; delegates contrast to `quality-gate` and scoring to `visual-critique` — never self-grades. |
| **interactive-landing-page** | `landing-page`, `landing-3d` | `landing-page`: premium Lenis+GSAP scroll-motion pages (art-direction map, reference grounding, reduced-motion gate, forced critique). `landing-3d`: real-time 3D/WebGL scroll pages as one self-contained Three.js file — capability fallback (no-WebGL/reduced-motion/low-power → poster), **hand-GLSL shader craft**, real-GPU QA. |
| **interaction-motion** | `motion` | Animate-only-with-purpose judgment gate → library router (CSS / Motion.dev / GSAP / Lenis) → every emission ships a `prefers-reduced-motion` fallback → linted by `quality-gate`. |
| **media-asset** | `generate` | **Optional, paid.** Generate an AI image/video via one provider (fal.ai) behind a hard spend gate — states cost, refuses without explicit confirmation, fails loud with a placeholder when no key. The default tier-1 hero visual (stock reads generic); the agent never handles the key. |
| **visual-critique** | `critique` | Multi-input UI audit (live URL, screenshot, source, or Figma) → prioritized findings table + a 13-category `/100` score (incl. **Craft & Finish** + an anti-slop pass). Contrast/a11y come from `quality-gate`; only judgment dimensions are model-scored. |
| **quality-gate** | `gate`, `behavior` | The deterministic source of truth. `gate`: WCAG contrast + lint + motion/anti-pattern checks → machine pass/fail (no partial credit). `behavior`: browser behavioral QA at multiple widths — no console errors, nothing stuck at opacity:0, scroll/pinned sections actually move, no decorative overlap on text, no empty/clipped regions. Fails loud without a browser MCP; never estimates. |
| **design-systems** | `design-system` | Emit/extend a project `DESIGN.md`: OKLCH token layers, 3-tier token schema (brand → theme → component/instance), theming, a11y-as-tokens, a decision log. Contrast validated by `quality-gate`, not self-attested. |
| **design-references** | `ingest`, `retrieve`, `synthesize` | The corpus owner. `ingest`: render a reference URL → extract computed palette/fonts/radii + screenshot as a corpus entry (degrades to WebFetch, never corpus-only). `retrieve`: tag-filtered multi-source shortlist. `synthesize`: blend ≥2 references into ONE original spec via an anti-copy divergence gate (each axis from a different parent). |
| **design-research** | `discover` | First-party user research: personas, journey maps, JTBD, semi-structured interviews, surveys, usability testing, heuristic evaluation. Every output cites evidence or flags assumptions — no fabricated quotes/findings. |
| **ux-strategy** | `ux-strategy` | Product direction: competitive analysis, design principles, experience/service maps, information architecture. Evidence-cited or assumption-flagged. |
| **prototyping-testing** | `prototype`, `heuristic-eval`, `verify` | `prototype`: pick the correct fidelity on the paper→wireframe→hi-fi→coded ladder and produce that artifact (never over-builds). `heuristic-eval`: Nielsen-10 with 0–4 severity. `verify`: browser QA via Lighthouse (a11y ≥90, perf ≥70) — deterministic, fails loud if the MCP is unavailable. |
| **design-ops** | `handoff`, `design-debt` | `handoff`: dev-ready spec (tokens, component states, breakpoints, a11y) with the scored audit delegated to `visual-critique`. `design-debt`: harvest design debt into a ledger (what/where/severity/fix) with drift detection vs the project `DESIGN.md`. |
| **designer-toolkit** | `toolkit` | Practitioner tools: design rationale (problem→option→tradeoff→choice), design-review decks, STAR case studies, and UX microcopy (errors, empty states, labels). |

### How the design suite hangs together

```
orchestrator ── routes ──▶ ui-design / interactive-landing-page / design-systems
      │                          │  │
      │                          │  └─ interaction-motion (motion) ─┐
      │                          └─ design-references (blend refs)   │
      ▼                                                              ▼
   forces:  build ──▶ quality-gate (contrast/a11y/behavior)  ──▶ visual-critique (score)
                         └────────────── refine loop ─────────────┘   (never self-graded)
```

### Recent: craft-generation upgrades (why the 3D/motion path got a lot better)

The suite used to produce *competent-but-templated* output. A deep-research pass (`docs/research/2026-08-03-award-motion-3d-web-craft.md`) found the "expensive" look is **hand-written GLSL + bespoke assets + anti-templating**, not the stack. The fixes now live in `interactive-landing-page/skills/knowledge/`:

- **`shader-craft.md`** — a safe hand-GLSL recipe library (dispersion glass, FBM domain-warp fog, GPGPU particles, baked lighting, cinematic post), made safe via LYGIA includes + a compile-in-real-GL discipline. Reverses the old "avoid shaders" stance.
- **`asset-pipeline.md`** — bespoke/generated hero visual as the default (stock is the last resort); GLB+Draco+KTX2 loading.
- **`cinematic-art-direction.md`** / **`cinematic-recipes.md`**, **`premium-finish.md`**, and a **real-visual-QA gate** (`quality-gate/.../visual-qa.md`) — plus a 13th critique category, **Craft & Finish**.

---

## System Design Skills — 1 plugin, 24 skills

Install: `/plugin install system-design-skills@skills-marketplace`. Two layers, split by verb so they don't collide — **design** phrasing hits a task skill, **lookup** phrasing hits a reference skill.

### Task skills (9) — use these to *build* something

Each is a decision procedure + a **"Make it concrete"** requirement that turns "we check X" into "the DB rejects not-X".

| Skill | Fires when you're… | Produces |
|-------|--------------------|----------|
| **design-an-api** | designing a new API/endpoint set | protocol (REST/gRPC/GraphQL/SOAP), URL shape, pagination, versioning, idempotency, status codes, gateway vs LB, auth |
| **choose-a-datastore** | picking a database/storage | DB model, consistency stance (CAP/PACELC, ACID vs BASE), sharding & replication, cache/object-store fit |
| **scale-a-system** | scaling for load/growth | ordered playbook — measure → index/pool → cache/CDN → replicas → shard → queues, each with trigger + tradeoff |
| **make-it-resilient** | adding fault-tolerance/HA | timeouts, backoff+jitter retries, circuit breakers, idempotency, distributed locks, failover, DR (RTO/RPO) |
| **secure-the-system** | designing auth / securing a system | auth mechanism (session/JWT/OAuth2/SSO), TLS, encryption, RBAC/ABAC, secret handling |
| **design-a-payment-flow** | designing money movement | rail (card/ACH/UPI/wallet), idempotency/no-double-charge, reconciliation, double-entry ledger, PSP webhooks |
| **choose-deployment-strategy** | picking a release strategy | blue-green / canary / rolling / recreate / A-B, matched to a K8s rollout + CI/CD stage |
| **apply-a-reference-architecture** | reusing a proven design | matches your problem to how Netflix/Uber/Discord/Gmail solved it — and what transfers vs doesn't |
| **system-design-blueprint** | starting a full design / interview | end-to-end walk: requirements → API → data model → scale → reliability → tradeoffs; **orchestrates the skills above** |

### Reference skills (15) — use these to *look up / explain* a concept

| Skill | Covers |
|-------|--------|
| **api-web-development** | HTTP/1-3, REST/gRPC/GraphQL/SOAP, load balancers, API gateways, reverse proxies, polling/SSE/WebSocket, URLs, ports, status codes |
| **database-and-storage** | sharding, replication, CAP/ACID, isolation levels, B-tree vs LSM, Kafka/queues, consistent hashing, CDC |
| **caching-performance** | Redis, CDN, cache strategies & eviction, Elasticsearch/ELK, latency numbers, web-performance metrics |
| **cloud-distributed-systems** | scalability, resiliency patterns, Lambda, unique-ID generators, idempotency, 12-factor, IaC, distributed locks, messaging |
| **security** | auth (cookie/session/JWT/SSO/OAuth2), HTTPS/TLS handshake, encryption, digital signatures, permission systems, VPN, SSH, 2FA |
| **real-world-case-studies** | Netflix, Uber, Twitter, Discord, Airbnb, TikTok, Figma, Reddit, Slack, Stack Overflow, YouTube, Disney Hotstar |
| **software-architecture** | microservices, DDD, design patterns, MVC/MVP/MVVM/VIPER, orchestration vs choreography, tradeoffs |
| **software-development** | garbage collection, load-balancing algorithms, OOP, paradigms, concurrency vs parallelism, data structures, endianness |
| **devops-cicd** | Kubernetes, Docker, deployment strategies, Terraform, CI/CD pipelines, observability, DevOps vs SRE |
| **payment-and-fintech** | VISA/ACH/UPI/SWIFT flows, Apple/Google Pay, reconciliation, double-payment avoidance, wallets, FX |
| **devtools-productivity** | Git internals & merge-vs-rebase, Linux commands/permissions/filesystem, diagram-as-code, shipping to prod, CPU usage |
| **how-it-works** | designing Gmail, Google Docs/Maps, stock exchange, chat, notifications, live streaming, search, proximity, quadtree, S3 |
| **computer-fundamentals** | OSI model, DNS, TCP vs UDP, paging vs segmentation, IPv4 vs IPv6, deadlock, process vs thread, SQL execution order |
| **ai-machine-learning** | how ChatGPT works, AI agents, data pipelines, open-source AI stack, DeepSeek, key data terms, Pandas |
| **technical-interviews** | SQL joins, request lifecycle (type google.com), the system-design interview framework, study materials |

The 9 task skills were benchmarked **with-skill vs without-skill** on realistic prompts (graded by independent agents): zero regressions; correctness ties the base model while the skill adds **1.5–3× named enforcers** (real constraints, state machines, exact configs). Evidence lives in each plugin's `evals/`.

---

## Repository layout

```
skills/                              ← repo root = the marketplace
├── .claude-plugin/marketplace.json  ← lists all 15 plugins (marketplace: skills-marketplace)
├── plugins/
│   ├── system-design/system-design-skills/   ← 24-skill architecture plugin
│   └── design/<plugin>/              ← 14 design-suite plugins, each:
│       ├── .claude-plugin/plugin.json
│       ├── skills/<skill>/SKILL.md
│       ├── skills/knowledge/*.md     ← the plugin's grounding knowledge
│       └── evals/                    ← fidelity/determinism guards
├── docs/                             ← plans, research, handoffs
└── README.md
```

Each plugin is self-contained: skills reference their own `../knowledge/*.md`, and cross-plugin references use relative paths (`../../../<plugin>/skills/knowledge/<file>.md`), so installing one plugin pulls exactly what it needs.

---

## Local development

Working *on* this repo (not just installing from it):

- Edit a skill under `plugins/<family>/<plugin>/skills/<skill>/SKILL.md`, then `/reload-plugins` to pick it up in this session.
- The `description:` frontmatter is the trigger — task skills lead with creation intent + a `Do NOT use for…` boundary; reference skills lead with *"Use when explaining/looking up…"*.
- Adding a plugin: create `plugins/design/<name>/.claude-plugin/plugin.json` + `skills/…`, then register it in `.claude-plugin/marketplace.json`.
- Repo conventions and agent rules live in `CLAUDE.md`; durable project state in `docs/HANDOFF.md`.

---

## License

Repo is MIT (see `LICENSE`). Bundled knowledge-base content derived from [ByteByteGo/system-design-101](https://github.com/ByteByteGoHq/system-design-101) is **CC BY-NC-ND 4.0** (non-commercial, no derivatives of that source). Third-party provenance and obligations are tracked in `THIRD-PARTY-NOTICES.md`.
