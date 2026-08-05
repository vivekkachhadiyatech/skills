<div align="center">

# Skills Marketplace

**A Claude Code plugin marketplace for design and system architecture.**

45+ skills across 15 installable plugins — build premium, non-templated UI, scroll-motion, and real-time 3D, or make grounded architecture decisions. Every design skill is reference-grounded and quality-gated so nothing self-attests.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Built for Claude Code](https://img.shields.io/badge/Built%20for-Claude%20Code-6E56CF.svg)](https://claude.com/claude-code)
[![Plugins](https://img.shields.io/badge/plugins-15-2ea44f.svg)](#the-two-families)
[![Skills](https://img.shields.io/badge/skills-45%2B-2ea44f.svg)](#design-suite)
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](#contributing)

[Install](#quick-start) · [Design Suite](#design-suite) · [System Design](#system-design) · [Structure](#repository-structure) · [Contributing](#contributing)

</div>

---

## Overview

This repository is a **plugin marketplace** — you install skills straight from GitHub, you don't clone or copy files. It ships two families:

- **🎨 Design Suite** — 14 plugins that turn a brief into premium, *non-templated* UI, scroll-motion, and WebGL/3D. Built as a pipeline: an orchestrator gates the request, routes to the right builder, and forces an adversarial **build → score → refine** loop. Contrast and accessibility come from a deterministic gate; scoring comes from an independent critic. Builders never grade their own work.
- **🏛️ System Design** — 1 plugin, 24 skills for architecture decisions and concept lookups, grounded in a benchmarked knowledge base distilled from [ByteByteGo/system-design-101](https://github.com/ByteByteGoHq/system-design-101).

## Highlights

- **Install from GitHub in two lines** — add the marketplace, install any plugin by name.
- **Nothing self-attests** — WCAG contrast, a11y, and behavior are checked deterministically by `quality-gate`; visual quality is scored by an independent `visual-critique`.
- **Reference-blended, not templated** — designs are synthesized from ≥2 real references through an anti-copy divergence gate.
- **Real 3D craft** — a hand-GLSL recipe library (dispersion glass, FBM fog, GPGPU particles, baked lighting, cinematic post) made safe with LYGIA includes and real-GL compilation.
- **Benchmarked** — the 9 system-design task skills were graded with-skill vs without-skill; evidence lives in each plugin's `evals/`.

## Quick start

In any Claude Code session, register the marketplace:

```text
/plugin marketplace add vivekkachhadiyatech/skills
```

Then install the plugins you want:

```text
# Design-suite entry point — pulls the build → gate → critique chain
/plugin install orchestrator@skills-marketplace

# Individual plugins
/plugin install ui-design@skills-marketplace
/plugin install interactive-landing-page@skills-marketplace
/plugin install quality-gate@skills-marketplace
/plugin install system-design-skills@skills-marketplace
```

Skills auto-trigger on intent — *"design a premium landing page"* routes through the design suite; *"design the API for X"* fires `design-an-api`. Manage everything with `/plugin` (list, enable, disable, remove).

> `owner/repo` resolves to `github.com/vivekkachhadiyatech/skills`. For a private repo, the machine running Claude Code needs read access; you can also pass a full URL to `/plugin marketplace add`.

**Where to start**

| Goal | Install |
|------|---------|
| Design/build UI the gated, reference-blended way | `orchestrator` |
| Premium scroll-motion / 3D landing pages | `interactive-landing-page` + `interaction-motion` |
| A deterministic contrast / a11y gate | `quality-gate` |
| Architecture & system-design help | `system-design-skills` |

## The two families

| Family | Plugins | Skills | Purpose |
|--------|:-------:|:------:|---------|
| Design Suite | 14 | 21 | Premium, gated, reference-blended UI · motion · 3D |
| System Design | 1 | 24 | Architecture decisions + concept references |

---

## Design Suite

A pipeline, not a pile. `orchestrator` is the front door: it gates the request, routes to the right builder, and enforces an independent score-and-refine loop. Builders call the graders rather than grading themselves.

```text
orchestrator ── routes ──▶ ui-design · interactive-landing-page · design-systems
     │                          │  │
     │                          │  └─ interaction-motion ──┐
     │                          └─ design-references        │
     ▼                                                      ▼
  forces:  build ─▶ quality-gate (contrast · a11y · behavior) ─▶ visual-critique (score)
                       └───────────────── refine loop ─────────────────┘
                                     (never self-graded)
```

### Build & orchestrate

| Plugin | Skills | What it does |
|--------|--------|--------------|
| **orchestrator** | `orchestrate` | Design-suite entry point. Zero-assumption gate → scans project design context → routes (build / audit / design-system) → enforces the build→score→refine loop → persists decisions to `system.md`. |
| **ui-design** | `ui-design` | Reference-blended UI build (component or full page). Classifies genre, retrieves ≥2 references, synthesizes a novel blend; delegates contrast to `quality-gate` and scoring to `visual-critique`. |
| **interactive-landing-page** | `landing-page`, `landing-3d` | Premium Lenis+GSAP scroll-motion pages, and real-time 3D/WebGL pages as one self-contained Three.js file — capability fallback (no-WebGL/reduced-motion/low-power → poster), hand-GLSL shader craft, real-GPU QA. |
| **interaction-motion** | `motion` | Animate-with-purpose judgment gate → library router (CSS / Motion.dev / GSAP / Lenis) → every emission ships a `prefers-reduced-motion` fallback → linted by `quality-gate`. |
| **media-asset** | `generate` | *Optional, paid.* AI image/video via one provider (fal.ai) behind a hard spend gate — states cost, refuses without confirmation, fails loud with a placeholder when no key. The agent never handles the key. |

### Evaluate & gate

| Plugin | Skills | What it does |
|--------|--------|--------------|
| **quality-gate** | `gate`, `behavior` | The deterministic source of truth. `gate`: WCAG contrast + lint + motion checks → machine pass/fail. `behavior`: browser QA at multiple widths — no console errors, nothing stuck invisible, scroll/pinned sections actually move, no overlap on text, no empty/clipped regions. |
| **visual-critique** | `critique` | Multi-input UI audit (URL, screenshot, source, or Figma) → prioritized findings + a 13-category `/100` score. Contrast/a11y come from `quality-gate`; only judgment dimensions are model-scored. |
| **prototyping-testing** | `prototype`, `heuristic-eval`, `verify` | Pick the correct fidelity on the paper→wireframe→hi-fi→coded ladder; run Nielsen-10 heuristics with 0–4 severity; browser QA via Lighthouse (a11y ≥90, perf ≥70). |

### Systems & references

| Plugin | Skills | What it does |
|--------|--------|--------------|
| **design-systems** | `design-system` | Emit/extend a project `DESIGN.md`: OKLCH token layers, 3-tier token schema, theming, a11y-as-tokens, a decision log. Contrast validated by `quality-gate`. |
| **design-references** | `ingest`, `retrieve`, `synthesize` | The corpus owner. Ingest a URL into a tagged corpus entry; retrieve a multi-source shortlist; synthesize ≥2 references into one original spec through an anti-copy divergence gate. |

### Research, strategy & ops

| Plugin | Skills | What it does |
|--------|--------|--------------|
| **design-research** | `discover` | First-party user research: personas, journey maps, JTBD, interviews, surveys, usability testing, heuristic evaluation. Every output cites evidence or flags assumptions. |
| **ux-strategy** | `ux-strategy` | Product direction: competitive analysis, design principles, experience/service maps, information architecture. |
| **design-ops** | `handoff`, `design-debt` | Dev-ready handoff specs (tokens, states, breakpoints, a11y) with the audit delegated to `visual-critique`; a design-debt ledger with drift detection against the project `DESIGN.md`. |
| **designer-toolkit** | `toolkit` | Practitioner tools: design rationale, design-review decks, STAR case studies, UX microcopy. |

---

## System Design

Install: `/plugin install system-design-skills@skills-marketplace`. Two layers, split by verb — **design** phrasing hits a task skill, **lookup** phrasing hits a reference skill.

### Task skills — decide and build

Each is a decision procedure plus a *"make it concrete"* requirement that turns "we check X" into "the datastore rejects not-X".

| Skill | Fires when you're… | Produces |
|-------|--------------------|----------|
| **design-an-api** | designing a new API/endpoint set | protocol (REST/gRPC/GraphQL/SOAP), URL shape, pagination, versioning, idempotency, status codes, gateway vs LB, auth |
| **choose-a-datastore** | picking a database/storage | DB model, consistency stance (CAP/PACELC, ACID vs BASE), sharding & replication, cache/object-store fit |
| **scale-a-system** | scaling for load/growth | ordered playbook — measure → index/pool → cache/CDN → replicas → shard → queues, each with trigger + tradeoff |
| **make-it-resilient** | adding fault-tolerance/HA | timeouts, backoff+jitter retries, circuit breakers, idempotency, distributed locks, failover, DR (RTO/RPO) |
| **secure-the-system** | designing auth / hardening | auth mechanism (session/JWT/OAuth2/SSO), TLS, encryption, RBAC/ABAC, secret handling |
| **design-a-payment-flow** | designing money movement | rail (card/ACH/UPI/wallet), no-double-charge idempotency, reconciliation, double-entry ledger, PSP webhooks |
| **choose-deployment-strategy** | picking a release strategy | blue-green / canary / rolling / recreate / A-B, matched to a K8s rollout + CI/CD stage |
| **apply-a-reference-architecture** | reusing a proven design | matches your problem to how Netflix/Uber/Discord/Gmail solved it — and what transfers vs doesn't |
| **system-design-blueprint** | starting a full design / interview | end-to-end: requirements → API → data model → scale → reliability → tradeoffs; orchestrates the skills above |

### Reference skills — look up and explain

| Skill | Covers |
|-------|--------|
| **api-web-development** | HTTP/1-3, REST/gRPC/GraphQL/SOAP, load balancers, API gateways, reverse proxies, polling/SSE/WebSocket, status codes |
| **database-and-storage** | sharding, replication, CAP/ACID, isolation levels, B-tree vs LSM, Kafka/queues, consistent hashing, CDC |
| **caching-performance** | Redis, CDN, cache strategies & eviction, Elasticsearch/ELK, latency numbers, web-performance metrics |
| **cloud-distributed-systems** | scalability, resiliency patterns, Lambda, unique-ID generators, idempotency, 12-factor, IaC, distributed locks |
| **security** | auth (cookie/session/JWT/SSO/OAuth2), HTTPS/TLS handshake, encryption, signatures, permission systems, VPN, SSH, 2FA |
| **real-world-case-studies** | Netflix, Uber, Twitter, Discord, Airbnb, TikTok, Figma, Reddit, Slack, Stack Overflow, YouTube, Disney Hotstar |
| **software-architecture** | microservices, DDD, design patterns, MVC/MVP/MVVM/VIPER, orchestration vs choreography, tradeoffs |
| **software-development** | garbage collection, load-balancing algorithms, OOP, paradigms, concurrency vs parallelism, data structures |
| **devops-cicd** | Kubernetes, Docker, deployment strategies, Terraform, CI/CD pipelines, observability, DevOps vs SRE |
| **payment-and-fintech** | VISA/ACH/UPI/SWIFT flows, Apple/Google Pay, reconciliation, double-payment avoidance, wallets, FX |
| **devtools-productivity** | Git internals & merge-vs-rebase, Linux commands/permissions/filesystem, diagram-as-code, shipping to prod |
| **how-it-works** | Gmail, Google Docs/Maps, stock exchange, chat, notifications, live streaming, search, proximity, quadtree, S3 |
| **computer-fundamentals** | OSI model, DNS, TCP vs UDP, paging vs segmentation, IPv4 vs IPv6, deadlock, process vs thread, SQL order |
| **ai-machine-learning** | how ChatGPT works, AI agents, data pipelines, open-source AI stack, DeepSeek, key data terms, Pandas |
| **technical-interviews** | SQL joins, request lifecycle (type google.com), the system-design interview framework, study materials |

> Benchmarked with-skill vs without-skill on realistic prompts, graded by independent agents: zero regressions, correctness ties the base model, and the skill adds **1.5–3× named enforcers** (real constraints, state machines, exact configs). Evidence in each plugin's `evals/`.

---

## Repository structure

```text
skills/
├── .claude-plugin/
│   └── marketplace.json              # lists all 15 plugins (marketplace: skills-marketplace)
├── plugins/
│   ├── system-design/
│   │   └── system-design-skills/     # 24-skill architecture plugin
│   └── design/                       # 14 design-suite plugins, each:
│       └── <plugin>/
│           ├── .claude-plugin/plugin.json
│           ├── skills/<skill>/SKILL.md
│           ├── skills/knowledge/*.md # the plugin's grounding knowledge
│           └── evals/                # fidelity / determinism guards
├── docs/                             # specs, research, handoffs
├── scripts/                          # setup helpers (e.g. git hooks)
└── README.md
```

Each plugin is self-contained: skills reference their own `../knowledge/*.md`, and cross-plugin references use relative paths, so installing one plugin pulls exactly what it needs.

## Development

Working *on* the repo rather than installing from it:

- Edit a skill under `plugins/<family>/<plugin>/skills/<skill>/SKILL.md`, then run `/reload-plugins` to pick it up in the session.
- The `description:` frontmatter is the trigger — task skills lead with creation intent and a `Do NOT use for…` boundary; reference skills lead with *"Use when explaining / looking up…"*.
- Add a plugin: create `plugins/design/<name>/.claude-plugin/plugin.json` + `skills/…`, then register it in `.claude-plugin/marketplace.json`.
- Repo conventions live in `CLAUDE.md`; durable project state in `docs/HANDOFF.md`.
- This repo enables a pre-commit guard against committing to `main` — run `./scripts/setup-hooks.sh` once per clone.

## Contributing

Issues and pull requests are welcome. Branch per change (never commit to `main`), keep diffs surgical, and match the surrounding conventions in `CLAUDE.md`.

## License

MIT — see [`LICENSE`](LICENSE). Bundled knowledge-base content derived from [ByteByteGo/system-design-101](https://github.com/ByteByteGoHq/system-design-101) is licensed **CC BY-NC-ND 4.0** (non-commercial, no derivatives of that source). Third-party provenance and obligations are tracked in [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md).
