# System Design Knowledge Base

Deep-dive reference extracted from [ByteByteGo/system-design-101](https://github.com/ByteByteGoHq/system-design-101).
Source content lives in that repo's `data/guides/*.md` (400 guides, one diagram + prose each);
the GitHub README itself is now just a link index to `bytebytego.com/guides`.

Every one of the 400 source guides is covered across the 15 domain files below (audited, zero gaps).
Each concept section follows: **What it is → How it works → Architecture guidance → Diagram URL**.
Where a diagram carried structure the prose omitted, it was pixel-read and the detail is flagged inline.

Next step: convert these domain files into invocable Claude Code skills (one skill per domain, or task-oriented).

## Domains

| File | Concepts | Source guides | Focus |
|------|---------:|--------------:|-------|
| [api-web-development.md](api-web-development.md) | 30 | 50 | HTTP/1-3, REST/gRPC/GraphQL/SOAP, load balancers, API gateways, polling/SSE/WebSocket, API design & security |
| [cloud-distributed-systems.md](cloud-distributed-systems.md) | 37 | 49 | Scalability, resiliency, AWS Lambda, unique-ID generators, idempotency, 12-factor, IaC, distributed patterns |
| [database-and-storage.md](database-and-storage.md) | 24 | 47 | Sharding, replication, CAP/ACID, isolation levels, B-tree vs LSM, Kafka/queues, consistent hashing, CDC |
| [security.md](security.md) | 24 | 35 | Auth (cookie/session/JWT/SSO/OAuth2), HTTPS/TLS, encryption, signatures, permissions, VPN/SSH, 2FA |
| [real-world-case-studies.md](real-world-case-studies.md) | 24 | 32 | Netflix, Uber, Twitter, Discord, Airbnb, TikTok, Figma, Reddit, Slack architectures & reusable lessons |
| [caching-performance.md](caching-performance.md) | 18 | 29 | Redis, CDN, cache strategies & eviction, Elasticsearch/ELK, latency numbers, perf metrics |
| [software-development.md](software-development.md) | 26 | 26 | GC, load-balancing algorithms, OOP, paradigms, concurrency vs parallelism, data structures, endianness |
| [devops-cicd.md](devops-cicd.md) | 18 | 26 | Kubernetes, Docker, deployment strategies, Terraform, CI/CD, observability, DevOps vs SRE |
| [software-architecture.md](software-architecture.md) | 18 | 24 | Microservices, DDD, design patterns, MVC/MVP/MVVM/VIPER, orchestration vs choreography, tradeoffs |
| [payment-and-fintech.md](payment-and-fintech.md) | 18 | 20 | VISA/ACH/UPI/SWIFT flows, Apple/Google Pay, reconciliation, double-payment avoidance, wallets, FX |
| [devtools-productivity.md](devtools-productivity.md) | 16 | 20 | Git internals, Linux commands/permissions/filesystem, diagram-as-code, shipping to prod, CPU usage |
| [how-it-works.md](how-it-works.md) | 17 | 17 | Design Gmail/Docs/Maps/Stock Exchange/chat, quadtree, proximity service, live streaming, search |
| [computer-fundamentals.md](computer-fundamentals.md) | 12 | 12 | OSI model, DNS, TCP/UDP, paging vs segmentation, IPv4/6, deadlock, process vs thread, SQL execution |
| [ai-machine-learning.md](ai-machine-learning.md) | 8 | 8 | How ChatGPT works, AI agents, data pipelines, open-source AI stack, DeepSeek, key data terms |
| [technical-interviews.md](technical-interviews.md) | 5 | 5 | SQL joins, request lifecycle (type google.com), system-design interview framework |
| **Total** | **325** | **400** | (+ 6 concepts recovered from git history — see below) |

## Notes / source anomalies flagged during extraction

- `oauth-20-flows` guide mislabels Client Credentials/Implicit as SPA flows — diagram is authoritative (see security.md §9).
- `types-of-vpns` diagram URL is dead (404); that guide is diagram-only, so VPN-type breakdown isn't recoverable from source.
- Two api-web guides (`load-balancer-realistic-use-cases`, `how-nat-made-the-growth-of-the-internet-possible`) point at mismatched diagram URLs — flagged inline.
- Open-source AI stack guide spells the RAG lib "Cognita" (diagram) vs "Cognito" (prose); Pandas `DataFrame.append` in source is deprecated in current Pandas — both flagged inline.

License of source content: CC BY-NC-ND 4.0.

## Recovered from git history (concepts dropped from current repo)

The current GitHub repo has 400 guides. The pre-migration README (commit `44f1251`, Dec 2023, before PR #106 moved content into `data/guides/`) contained ~73 concepts. Cross-check found **6 that were never migrated** into `data/guides/` — recovered from history and appended to their domain docs (marked _"recovered from pre-migration README"_):

1. **Code First vs. API First** → `api-web-development.md`
2. **TCP/IP Encapsulation (OSI data flow)** → `computer-fundamentals.md`
3. **Data Is Cached Everywhere (cache layers)** → `caching-performance.md`
4. **Microservice Tech Stack (dev + prod)** → `software-architecture.md`
5. **Docker vs. Kubernetes — which to use** → `devops-cicd.md`
6. **Disney Hotstar — 5 Billion Emojis** → `real-world-case-studies.md`

All other old-README concepts map to a current guide (verified). Note: these reference historical `images/*.jpg` paths that no longer resolve; text was preserved verbatim from the diagram descriptions.

## Full repo manifest — every GitHub path accounted for

| Repo path | Count | Status |
|-----------|------:|--------|
| `data/guides/*.md` | 400 | ✅ All covered across the 15 domain docs (audited, 0 gaps) |
| `data/categories/*.md` | 15 | ✅ Intros captured below; they are frontmatter + a 1-2 paragraph domain blurb only (no per-concept substance) |
| `README.md` | 1 | ✅ Now a link-only ToC → `bytebytego.com/guides`; its former inline content = the 400 guides + the 6 recovered above |
| `scripts/readme.ts` | 1 | ⚙️ Build tool: auto-generates README ToC from `data/`. No knowledge content |
| `package.json`, `pnpm-lock.yaml` | 2 | ⚙️ Deps for the README script. No knowledge content |
| `.github/workflows/welcome.yml` | 1 | ⚙️ CI: greets new contributors. No knowledge content |
| `.github/banner.jpg` | 1 | 🖼️ Repo banner. No knowledge content |
| `CONTRIBUTING.md`, `LICENSE.md`, `.gitignore` | 3 | 📄 Contribution guide / CC BY-NC-ND 4.0 license / git ignores. No knowledge content |

Nothing with technical substance is unaccounted for. Every diagram referenced by a covered guide is either summarized from the guide's prose or pixel-read (≈120 diagrams read); a handful of dead/mismatched diagram URLs are flagged inline in the docs and in the anomalies note above.

## Official domain definitions (from `data/categories/*.md`)

- **API & Web Development** — Building sites/apps by combining frontend UI, backend logic, and databases; APIs are the building blocks that let these communicate via standardized protocols (REST, GraphQL) while keeping components cleanly separated.
- **AI & Machine Learning** — Used in recommendation systems, image recognition, NLP, and more; basics of how AI/ML work plus real-world applications.
- **Caching & Performance** — Caching stores a copy of a resource and serves it back on request (e.g. a rendered page), reducing generation time and server load.
- **Cloud & Distributed Systems** — The backbone of modern architecture: building scalable, reliable, high-performance systems; fundamental concepts, best practices, real-world examples.
- **Computer Fundamentals** — CS/SE foundations that make system-design aspects easier to understand.
- **Database & Storage** — Databases store and manage the data powering apps; relational, NoSQL, in-memory, key-value each have strengths/weaknesses; best choice depends on requirements.
- **DevOps & CI/CD** — DevOps combines development + IT operations to shorten the SDLC with continuous delivery at high quality (complementary to Agile); CI/CD introduces automation into build/test/deploy.
- **DevTools & Productivity** — Tools/techniques to build, test, deploy software and work more efficiently.
- **How It Works?** — Understanding how real systems work, applied to system design.
- **Payment & Fintech** — Architecture of payment and fintech systems (popular in system-design interviews).
- **Real-World Case Studies** — Architecture, design, and scalability of popular tech companies (Twitter, Netflix, Uber…) and how they evolved.
- **Security** — Protecting systems from unauthorized access, breaches, and threats; key concepts and best practices for secure design.
- **Software Architecture** — Converting software characteristics (flexibility, scalability, reusability, security) into a structured solution meeting technical + business needs while optimizing quality attributes.
- **Software Development** — The systematic process of designing, coding, testing, and maintaining software across many disciplines.
- **Technical Interviews** — Preparing for interviews that test problem-solving, coding, and technical knowledge (coding challenges, system-design questions, tips).
