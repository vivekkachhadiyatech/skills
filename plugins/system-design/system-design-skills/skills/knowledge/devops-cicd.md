# DevOps & CI/CD — Deep-Dive Knowledge

Container orchestration (Kubernetes, Docker), deployment strategies, CI/CD, infrastructure-as-code (Terraform), observability, and the DevOps/SRE/Platform-Engineering discipline. Grounded in the ByteByteGo system-design-101 guide set. Audience: developers and architects.

## Concept index (18 concepts, from 26 source files)

1. Kubernetes: architecture & core objects
2. Kubernetes design patterns (top 10)
3. Kubernetes service types
4. Kubernetes ecosystem, tooling & commands
5. Docker: architecture & core concepts
6. Docker best practices
7. Deployment strategies (service-level & Kubernetes-level)
8. CI/CD pipelines
9. Terraform / Infrastructure-as-Code
10. Observability: logging, tracing, metrics
11. Metrics database selection
12. Metrics collection: push vs pull
13. Log parsing (CLI)
14. Cloud-native anti-patterns
15. DevOps vs NoOps
16. DevOps vs SRE vs Platform Engineering
17. Dev-to-tester ratio shift
18. Nginx architecture; plus a DevOps reading list

---

## 1. Kubernetes: architecture & core objects

**What it is.** Kubernetes (k8s) is an open-source container orchestration system for automating container deployment, scaling, and management. Its design is heavily influenced by Google's internal **Borg** system. Originally built by Google, now maintained by the CNCF (Cloud Native Computing Foundation).

**How it works.** A cluster is a set of worker machines (**nodes**) that run containerized apps; every cluster has at least one worker node. The **control plane** manages the worker nodes and their Pods. In production the control plane runs across multiple machines and the cluster runs multiple nodes for fault tolerance and high availability.

Control plane components:
- **API Server** — talks to all components; every operation on pods is executed by talking to the API server. (Diagram: Admin UI / CLI both enter the cluster through the API Server.)
- **Scheduler** — watches pod workloads and assigns newly created pods to nodes.
- **Controller Manager** — runs controllers: Node Controller, Job Controller, EndpointSlice Controller, ServiceAccount Controller.
- **etcd** — key-value store; the backing store for all cluster data.

Node components:
- **Pod** — a group of containers; the smallest unit k8s administers. A single IP address is applied to every container within the pod. (Diagram: each node hosts multiple pods, and a pod can hold one or several containers.)
- **Kubelet** — agent on each node; ensures containers are running in a Pod.
- **Kube-proxy** — network proxy on each node; routes traffic coming into a node from the Service and forwards work to the correct containers.
- (Diagram also shows **docker** as the container runtime sitting on each worker node beneath kubelet/kube-proxy.)

**Architecture guidance.** Use k8s when you need declarative, self-healing orchestration of many containers across many machines. Multi-machine control plane + multi-node is the production baseline for HA; a single node is fine only for dev. etcd is the single source of cluster truth — protect and back it up. Pods (not containers) are the scheduling and networking unit; design around the shared-IP-per-pod model.

Diagram: https://assets.bytebytego.com/diagrams/0245-k8s.png

## 2. Kubernetes design patterns (top 10)

**What it is.** Ten reusable patterns (from the Red Hat Developer Blog) for building applications that run well on Kubernetes, grouped into four categories.

**How it works.**

*Foundational* (fundamentals for automation regardless of app nature):
- **Health Probe** — every container must implement observable APIs so the platform can manage it. (Diagram: container exposes API endpoints the platform hits to process health and metrics — liveness/readiness style probes.)
- **Predictable Demands** — declare application requirements and runtime dependencies; every container declares its resource profile (CPU/memory requests). (Diagram: pods with declared CPU/memory get correctly scheduled; over-request → pod rejected.)
- **Automated Placement** — the principles of the k8s scheduling algorithm; inputs (predicates + priorities: filtered nodes, qualified nodes, node scoring) produce an assignment of the pod to a selected node.

*Structural* (organizing containers within a Pod):
- **Init Container** — a separate lifecycle for initialization tasks; init containers run to completion in sequence before app containers start.
- **Sidecar** — extends a container's functionality without changing it (diagram example: a main app container `node.js` plus a `git` sidecar sharing data via a shared volume — main writes, sidecar polls).

*Behavioral* (Pod lifecycle management):
- **Batch Job** — manages isolated atomic units of work; runs pods to completion, can run in parallel.
- **Stateful Service** — creates distributed stateful applications with persistent networking, persistent identity, and persistent storage (diagram: StatefulSet with stable per-pod identity + PVCs bound to a storage provider).
- **Service Discovery** — how clients discover services (diagram: Pods reached through a Service abstraction within the cluster).

*Higher-level* (application management):
- **Controller** — monitors current state and reconciles it toward the declared target state (observe → analyze → act loop).
- **Operator** — encodes operational knowledge in algorithmic/automated form; extends the Controller pattern with Custom Resource Definitions (CRDs). (Diagram plots Operators higher on the "flexibility & complexity" axis than plain Controllers/ConfigMaps.)

**Architecture guidance.** Start with Foundational patterns — health probes and resource declarations are non-negotiable for reliable scheduling and self-healing. Use Sidecar to add cross-cutting concerns (logging, proxy, sync) without touching the app image. Use Init Containers for ordered setup. Reach for Operator/CRD only when you have genuine operational domain knowledge to automate (e.g., managing a database's backup/failover); it is the most complex and flexible option, so don't build one where a Controller or Helm chart suffices.

Diagram: https://assets.bytebytego.com/diagrams/0372-top-10-k8s-design-patterns.png

## 3. Kubernetes service types

**What it is.** A Service is the method for exposing a network application running as a set of Pods so users/other services can reach it. The `type` property in the Service spec determines how it is exposed. Four types.

**How it works.**
- **ClusterIP** — default and most common. Assigns a cluster-internal IP; the service is only reachable **within** the cluster. (Diagram: traffic → Service (cluster-internal IP) → Pods.)
- **NodePort** — exposes the service outside the cluster by opening a cluster-wide port on every node on top of ClusterIP; reach it via `NodeIP:NodePort`. (Diagram: external traffic hits a port on each Node, forwarded to the Service, then Pods.)
- **LoadBalancer** — exposes the Service externally using a cloud provider's load balancer. (Diagram: traffic → cloud Load Balancer → Service → Pods; LB assigns requests.)
- **ExternalName** — maps a Service to a domain name. Commonly used to represent an external resource (e.g., an external database) as a Service inside k8s. (Diagram: Service maps to a domain name pointing at an external service.)

**Architecture guidance.** ClusterIP for internal-only service-to-service traffic (the default; keep it internal). NodePort for simple external access or when there's no cloud LB (rough, port-range-limited — good for dev/on-prem, not polished production ingress). LoadBalancer for production external exposure on a cloud — but one LB per service can get expensive, so front many services with an Ingress controller instead. ExternalName to alias external dependencies behind a stable in-cluster name (no proxying, just DNS CNAME).

Diagram: https://assets.bytebytego.com/diagrams/0005-4-k8s-service-types.png

## 4. Kubernetes ecosystem, tooling & commands

**What it is.** The broad landscape of tools around k8s, plus the "periodic table" of components and a command cheat sheet. Three source guides cover this: **kubernetes-periodic-table**, **kubernetes-tools-ecosystem**, **kubernetes-tools-stack-wheel**, and **the-ultimate-kubernetes-command-cheatsheet**.

**How it works.**
- **Periodic table** — a visual catalog of ~120 crucial Kubernetes components, laid out like the elements, to help navigate the landscape (developer / sysadmin / cloud audience). (Reference guide — image is the substance.)
- **Tools ecosystem** — an illustration covering six aspects of the ecosystem: Security, Networking, Container Runtime, Cluster Management, Monitoring & Observability, and Infrastructure Orchestration. Practitioners must be well-versed across these to ensure reliability, security, and performance.
- **Tools stack wheel** — a decision aid; the tooling space is vast and evolving, and the wheel helps choose the right combination of tools per use case.
- **Command cheat sheet** — the most important kubectl commands grouped by purpose: Kubernetes Setup, General Cluster Management, Deployments, Pod Inspection, Troubleshooting & Configuration, and Miscellaneous (services, config maps, ingresses).

**Architecture guidance.** These are reference/catalog resources rather than prescriptive designs — treat them as maps. When selecting tools, anchor on the six ecosystem aspects (security, networking, runtime, cluster mgmt, observability, IaC) so you cover every layer rather than accumulating tools without strategy (see anti-pattern §14). The command groupings mirror the operational workflow: set up → manage cluster → deploy → inspect pods → troubleshoot.

Diagrams: https://assets.bytebytego.com/diagrams/0108-kubernetes-periodic-table.png · https://assets.bytebytego.com/diagrams/0109-kubernetes-tools-ecosystem.png · https://assets.bytebytego.com/diagrams/0110-kubernetes-tools-stack-wheel.png · https://assets.bytebytego.com/diagrams/0248-kubernetes-command-cheatsheet.png

## 5. Docker: architecture & core concepts

**What it is.** Docker packages an application and its dependencies into a portable container. Two source guides: **how-does-docker-work** (architecture) and **top-8-must-know-docker-concepts**.

**How it works — architecture** (three components):
- **Docker client** — talks to the Docker daemon (issues `docker build`, `docker pull`, `docker run`).
- **Docker host** — runs the **Docker daemon**, which listens for Docker API requests and manages Docker objects: images, containers, networks, volumes.
- **Docker registry** — stores images; Docker Hub is the public registry.

`docker run` flow: Docker pulls the image from the registry → creates a new container → allocates a read-write filesystem to the container → creates a network interface connecting the container to the default network → starts the container. (Diagram legend distinguishes the Build / Pull / Run paths: build and pull produce/fetch images on the host; run turns an image into running containers.)

**How it works — eight concepts:**
- **Dockerfile** — instructions to build an image (base image, dependencies, run command). Diagram example: `FROM node:14-alpine`, `WORKDIR /app`, `CMD ["node","index.js"]`.
- **Docker Image** — lightweight standalone package with everything to run the app (code, libraries, dependencies); built from a Dockerfile; versioned.
- **Docker Container** — a running instance of an image; isolated from other containers and the host; reproducible.
- **Docker Registry** — centralized store for distributing images (Docker Hub default public; private registries possible).
- **Docker Volumes** — persist data generated by containers outside the container filesystem; shareable between containers.
- **Docker Compose** — defines and runs multi-container apps (single `docker-compose.yml` builds/manages the whole stack).
- **Docker Networks** — enable communication between containers and host; custom networks isolate or selectively connect containers (all sharing the host kernel).
- **Docker CLI** — primary interface: build images, run containers, manage volumes, etc.

**Architecture guidance.** The client/daemon/registry split means the daemon is the trust and resource boundary — secure it. Use Volumes for any state you can't lose (containers are ephemeral; their RW layer dies with them). Use Compose for local multi-service dev; it does not replace an orchestrator (k8s) in production. Custom networks over the default bridge when you want isolation between service groups. The "it works on my machine" problem is the whole point — ship the image, not the machine.

Diagrams: https://assets.bytebytego.com/diagrams/0414-how-does-docker-work.png · https://assets.bytebytego.com/diagrams/0012-8-must-know-docker-concepts.png

## 6. Docker best practices

**What it is.** Nine practices for efficient, secure containerization.

**How it works.**
1. **Use official images** — security, reliability, regular updates.
2. **Use a specific image version** — the `latest` tag is unpredictable and causes unexpected behavior; pin versions.
3. **Multi-stage builds** — reduce final image size by excluding build tools/dependencies from the runtime image.
4. **Use `.dockerignore`** — exclude unnecessary files; faster builds, smaller images.
5. **Use the least-privileged user** — don't run as root; limit container privileges.
6. **Use environment variables** — flexibility and portability across environments.
7. **Order matters for caching** — order Dockerfile steps from least- to most-frequently changing to maximize layer-cache hits.
8. **Label your images** — better organization and image management.
9. **Scan images** — find vulnerabilities before they grow.

**Architecture guidance.** These map directly onto cloud-native anti-patterns (§14): pinned versions + multi-stage builds + `.dockerignore` fight "bloated images"; least-privileged user + scanning are baseline security. The caching-order rule is the single biggest CI build-time win — put `COPY package.json && install` before `COPY . .` so dependency layers cache across code changes.

Diagram: https://assets.bytebytego.com/diagrams/0016-9-docker-best-practices-you-must-know.png

## 7. Deployment strategies (service-level & Kubernetes-level)

**What it is.** Risk-mitigation strategies for deploying/upgrading services. Three source guides merged here: **how-to-deploy-services** (service-level), **kubernetes-deployment-strategies** (k8s-level, six strategies), and **top-5-most-used-deployment-strategies** (a top-5 list). Deploying/upgrading is inherently risky; these strategies trade cost, complexity, downtime, and blast radius.

**How it works.**

| Strategy | Downtime | Mechanism | Trade-off |
|---|---|---|---|
| **Multi-Service / Big Bang / Recreate** | Yes (Recreate) | Deploy new versions to all services at once; Recreate terminates all old instances then creates new ones | Easiest to implement; hard to test/manage dependencies; hard/unsafe rollback. Use for non-critical apps or early development. |
| **Rolling Update** | No | Update instances one by one; LB keeps routing to healthy instances, maintaining availability | Good for periodic releases; slower; mixed versions live simultaneously. |
| **Blue-Green** | No | Two identical environments — blue (current/prod) and green (staging, one version ahead). Test in green, then switch 100% of traffic; green becomes prod | Simple, instant rollback (switch back). Expensive — two production-quality environments. Use for high-stakes updates. |
| **Canary** | No | Release the new version to a subset of users/servers first (diagram: 80% V1 / 20% V2), monitor, then gradually migrate everyone | Cheaper than blue-green, easy rollback. No staging → you test in production; more complex to monitor while shifting traffic. |
| **Shadow** | No | Mirror a copy of live traffic to the new version for testing **without affecting** production users | Most complex; needs mock services to interact with the new version. Use to validate performance/behavior in a real environment. |
| **A/B Testing** | N/A | Run different versions concurrently in prod, each an "experiment" for a subset of users (diagram: V1=50%, V2=25%) | Cheap way to test features/UX in production; must control rollout so features aren't shipped by accident. |
| **Feature Toggle** | — | (Listed in top-5) Gate features behind flags to decouple deploy from release | Enables dark launches and instant kill-switch without redeploy. |

**Architecture guidance.** Decision cues: need instant, clean rollback and can afford double infra → **Blue-Green**. Need to limit blast radius and validate on real users cheaply → **Canary**. Steady, low-risk periodic releases → **Rolling**. Want to test the new version against real traffic with zero user risk → **Shadow** (accept the complexity/mock cost). Comparing UX/business metrics between versions → **A/B**. Decouple "deployed" from "released" → **Feature Toggle**. Only accept downtime (Recreate/Big Bang) for non-critical or dev workloads. Canary's core pitfall: no staging means production is your test bed, so monitoring must be solid before you start shifting traffic.

Diagrams: https://assets.bytebytego.com/diagrams/0166-deployment-strategies.png · https://assets.bytebytego.com/diagrams/0247-kubernates-deployment-strategy.jpeg · https://assets.bytebytego.com/diagrams/0358-the-most-popular-deployment-strategies.png

## 8. CI/CD pipelines

**What it is.** Continuous Integration / Continuous Delivery (or Deployment) automates the SDLC stages — development, testing, deployment, maintenance — for faster, more reliable releases. Two source guides: **cicd-pipeline-explained-in-simple-terms** and **cicd-simplified-visual-guide**.

**How it works.**
- **SDLC with CI/CD:** code pushed to a git repo triggers an automated build and test. End-to-end (e2e) tests validate the code. If tests pass, code can auto-deploy to staging/production; if issues are found, code goes back to development for bug fixing. Result: fast feedback, less production risk. (Diagram: Develop → Staged Changes (tracked by git) → Commit → Push → E2E Tests → Deploy, cycling in the local repo.)
- **CI (Continuous Integration):** automates build, test, and merge. Code changes are frequently combined into a shared repository with automatic checks that the new code works with existing code. Runs tests on every commit to catch integration issues early; encourages frequent commits and rapid feedback. (Diagram CI arc: Checkout repo → Build → Integration test / Test on → back to merge.)
- **CD (Continuous Delivery/Deployment):** automates release processes — infrastructure changes and deployment — so software can be released reliably at any time. May also automate manual testing and approval steps before production. Continuous **Deployment** goes further: automatically puts code changes into real-world production smoothly and reliably. (Diagram CD arc: package → Staging Environment → E2E Tests → Production Environment → Logging & Monitoring, with a "bugs detected" feedback path.)

**Typical pipeline stages:** developer commits → CI server detects change and triggers build → compile + test (unit, integration) → results reported to developer → on success, artifacts deployed to staging → further staging tests → CD deploys approved changes to production.

**Architecture guidance.** CI is about integrating small changes often to surface conflicts early; CD is about making release a non-event. Fast feedback is the whole value — keep the pipeline quick (see Docker layer-caching, §6). Gate production behind automated e2e tests plus (for Delivery) an approval step; use full Continuous Deployment only when your test coverage and monitoring justify skipping the manual gate. Missing CI/CD is itself a cloud-native anti-pattern (§14) — manual deploys are error-prone and slow. Note both source guides overlap heavily; the pipeline guide is the substantive one, the visual guide is a lighter recap.

Diagrams: https://assets.bytebytego.com/diagrams/0140-ci-cd-pipeline.png · https://assets.bytebytego.com/diagrams/0141-ci-cd-workflow.png

## 9. Terraform / Infrastructure-as-Code

**What it is.** Terraform turns declarative code into real cloud infrastructure across 1000+ providers (AWS, Azure, GCP, Kubernetes, etc.).

**How it works** (four-stage workflow):
1. **Write** — define resources, providers, and configurations in Terraform config files. Use variables, modules, and functions for reusable, maintainable code; integrate community/public module registries for ready-made modules. (Diagram: developer authors Terraform Code, optionally pulling from a Public Module Registry maintained by the community, stored in git/GitLab/Bitbucket.)
2. **Plan** — `terraform plan` previews the changes Terraform will make; compares the **desired state** (config files) against the **current state** (state file). Can be triggered in a CI/CD pipeline.
3. **Apply** — `terraform apply` creates/updates/deletes resources per the plan; Terraform makes API calls to the specified providers to provision resources; the **state file is updated** to reflect the new state.
4. **Infrastructure Ready** — the state file is the single source of truth for current infrastructure; it enables version control and team collaboration on future changes.

**Architecture guidance.** The **state file is the crux** — it's the source of truth and the coordination point, so store it remotely with locking (never commit local state to a shared repo, never let two applies race). Always review `plan` output before `apply`, and wire `plan` into CI so changes are peer-reviewed. Factor repeated infra into modules; pull vetted community modules rather than reinventing. IaC directly counters the "mutable infrastructure" anti-pattern (§14) by making infra reproducible and disposable.

Diagram: https://assets.bytebytego.com/diagrams/0225-how-terraform-creates-infra-at-scale.png

## 10. Observability: logging, tracing, metrics

**What it is.** The three pillars of system observability, each with distinct definitions, volumes, and typical architectures.

**How it works.**
- **Logging** — records discrete events (an incoming request, a DB visit). **Highest volume.** The **ELK stack** (Elasticsearch-Logstash-Kibana) is commonly used to build a log analysis platform. Define a standardized logging format across teams so keyword search works over massive log volumes. (Diagram: each host runs Logstash shipping to Elasticsearch, visualized in Kibana.)
- **Tracing** — usually **request-scoped**: follows one request through API gateway → load balancer → service A → service B → database, visualized end-to-end. Useful for identifying bottlenecks. **OpenTelemetry (OTel)** unifies all three pillars in a single framework. (Diagram: each service uses OTel Auto-Instrumentation / OTel API / OTel SDK → an OTel Collector → exports metrics to Grafana, logs to DataSet, traces to Lightstep / Honeycomb / Jaeger.)
- **Metrics** — aggregatable information (service QPS, API responsiveness, service latency). Raw data recorded in time-series DBs like **InfluxDB**; **Prometheus** pulls and transforms the data per pre-defined alerting rules; data then goes to **Grafana** for display or to an **Alert Manager** that sends email/SMS/Slack alerts. (Diagram Venn: Metrics = aggregatable, low volume; Logging = events, high volume; Tracing = request-scoped, in between.)

**Architecture guidance.** Pick the pillar by question: "what happened and when?" → logs; "why is this one request slow / where's the bottleneck?" → traces; "is the system healthy in aggregate / should I alert?" → metrics. Volume/cost rises logs > traces > metrics, so alert on metrics (cheap, aggregatable), sample traces, and index logs selectively. Standardize log format up front. OpenTelemetry as the collection standard lets you unify all three and swap backends without re-instrumenting.

Diagram: https://assets.bytebytego.com/diagrams/0264-logging-tracing-metrics.png

## 11. Metrics database selection

**What it is.** Choosing storage for a metric-collecting system — a common system-design-interview question. The storage system is the heart of the design.

**How it works.** The data access pattern: each label on the y-axis is a **time series** (uniquely identified by name + labels); the x-axis is time. **Write load is heavy** — millions of operational metrics per day, many collected at high frequency → write-heavy traffic. **Read load is spiky/bursty** — visualization and alert services query with bursty access patterns.

Why not general-purpose stores:
- **Relational (e.g., MySQL):** not optimized for time-series operations. Computing a moving average over a rolling window needs complicated, hard-to-read SQL. Tagging/labeling requires an index per tag. Performs poorly under constant heavy write load; needs expert-level tuning at scale and still may not perform.
- **NoSQL (e.g., Cassandra, Bigtable):** *can* handle time-series in theory, but requires deep knowledge of each store's internals to design a scalable schema for storing/querying time-series efficiently.

Conclusion: with **industrial-scale time-series databases readily available**, using a general-purpose relational or NoSQL store is not appealing. Don't build your own storage either.

**Architecture guidance.** Reach for a purpose-built time-series database (the guide names InfluxDB elsewhere, §10) rather than bending a relational or NoSQL store to the workload. Decision cue: heavy sustained writes + spiky aggregation reads + label/tag cardinality = TSDB territory. Watch tag cardinality — it's the classic scaling pitfall for metric stores.

Diagram: https://assets.bytebytego.com/diagrams/0273-metrics-access-pattern.jpg

## 12. Metrics collection: push vs pull

**What it is.** Two ways metrics data is collected — pull or push. A routine debate with no clear winner; this guide details the **pull** model (used by Prometheus-style systems).

**How it works (pull model over HTTP).** Dedicated **metric collectors** periodically pull metric values from running applications.
- The collector must know the complete list of service endpoints. A naive approach — a file of DNS/IP for every endpoint on the collector servers — is hard to maintain in large-scale environments where servers are added/removed frequently (risk of missing new servers).
- The scalable solution is **Service Discovery** (Kubernetes, Zookeeper, etc.): services register their availability and the collector is notified when the endpoint list changes. Service Discovery holds config rules about when/where to collect. (Diagram Fig. 2: Service Discovery stores per-target config like `region`, `type: mysql`, `host: 10.10.11.1`.)

Pull model details (Fig. 3):
1. Collector fetches config metadata of service endpoints from Service Discovery — pulling interval, IP addresses, timeout, retries.
2. Collector pulls metrics via a pre-defined HTTP endpoint (e.g., `/metrics`); the service adds a client library to expose it.
3. Optionally, the collector registers a change-event notification with Service Discovery to learn of endpoint changes, or polls periodically.

**Architecture guidance.** Pull fits dynamic environments (k8s) because Service Discovery removes manual endpoint bookkeeping and the collector always knows current targets. Pull's natural fit: scrapeable `/metrics` endpoints + service discovery. Push is preferable for short-lived jobs or when targets can't be reached by the collector (behind NAT/firewalls) — but the guide only elaborates the pull side, so treat push specifics as out of scope here.

Diagram: https://assets.bytebytego.com/diagrams/0274-metrics-push-pull.png

## 13. Log parsing (CLI)

**What it is.** The top six Unix commands for parsing/analyzing log files from the command line.

**How it works.**
- **grep** — searches input files, selecting lines matching one or more patterns.
- **cut** — cuts out selected portions of each line and writes to stdout.
- **sed** — reads files, modifying input per a list of commands (stream editor).
- **awk** — scans each input file for lines matching a set of patterns (field processing).
- **sort** — sorts text and binary files by lines.
- **uniq** — compares adjacent lines and writes each unique line to output (requires sorted input to dedupe globally).

Often combined. Example — list timestamps (column 2) when an exception occurs for `xxService`:
```bash
grep "xxService" service.log | grep "Exception" | cut -d" " -f 2
```

**Architecture guidance.** These are the fast, dependency-free first line of log investigation before reaching for ELK/Kibana (§10) — grep to filter, cut/awk to extract fields, sort|uniq to aggregate. Pitfall: `uniq` only dedupes adjacent lines, so `sort | uniq` (or `sort -u`) for global counts; use `uniq -c` for frequency.

Diagram: https://assets.bytebytego.com/diagrams/0263-log-parsing.png

## 14. Cloud-native anti-patterns

**What it is.** Common pitfalls to avoid when building cloud-native applications; awareness of them leads to more robust, scalable, cost-efficient systems.

**How it works — the anti-patterns:**
- **Monolithic architecture** — one large, tightly coupled app; hinders scalability and agility.
- **Ignoring cost optimization** — cloud services are expensive; no optimization → budget overruns.
- **Mutable infrastructure** — infra should be disposable and never modified in place; failing this causes configuration drift, more maintenance, less reliability.
- **Inefficient DB access patterns** — overly complex queries or missing indexing → performance degradation and DB bottlenecks.
- **Large containers / bloated images** — increase deployment times, consume more resources, slow scaling.
- **Ignoring CI/CD pipelines** — deployments become manual and error-prone, impeding release speed/frequency.
- **Shared resources dependency** — apps relying on shared resources (e.g., a shared database) create contention and bottlenecks.
- **Too many cloud services without a strategy** — using many services without a clear strategy creates complexity and management burden.
- **Stateful components** — persistent state in apps adds complexity, hinders scalability, limits fault tolerance.

**Architecture guidance.** This is the negative-space checklist for everything else in this doc: prefer immutable infra (→ Terraform §9), keep images lean (→ Docker best practices §6), automate delivery (→ CI/CD §8), design services stateless and push state to backing stores (→ k8s Stateful Service pattern §2 when state is unavoidable), and avoid shared-DB coupling. Use it as a pre-launch review gate.

Diagram: https://assets.bytebytego.com/diagrams/0070-cloud-native-anti-patterns.png

## 15. DevOps vs NoOps

**What it is.** A comparison of traditional SDLC, DevOps, and NoOps.

**How it works.**
- **Traditional SDLC** — code, build, test, release, and monitoring are **siloed** functions; each stage works independently and hands over to the next.
- **DevOps** — encourages continuous development and collaboration between developers and operations; shortens the overall lifecycle; provides continuous software delivery.
- **NoOps** — a newer concept enabled by serverless. With **FaaS** (Function-as-a-Service) and **BaaS** (Backend-as-a-Service), cloud providers handle most operations tasks; developers focus on feature development and automate ops. Pragmatic for startups / smaller-scale applications; shortens the SDLC even more than DevOps.

**Architecture guidance.** Decision cue by scale/ownership: siloed handoffs are the baseline to move away from; DevOps suits teams that own build-through-monitor and want collaboration + continuous delivery; NoOps suits small/startup workloads that fit serverless (FaaS/BaaS) and want to offload ops to the provider. NoOps isn't "no operations" — it's ops absorbed by the platform, so it trades control/portability for reduced operational burden.

Diagram: https://assets.bytebytego.com/diagrams/0099-devops-vs-noops.png

## 16. DevOps vs SRE vs Platform Engineering

**What it is.** Three related disciplines that emerged at different times, all aimed at improving collaboration, automation, and efficiency across software development and operations. (Guest author: Xiong Wang.)

**How it works.**
- **DevOps** — introduced 2009 by Patrick Debois and Andrew Shafer at the Agile conference; bridges the gap between development and operations via a collaborative culture and shared responsibility for the whole SDLC.
- **SRE (Site Reliability Engineering)** — pioneered by Google in the early 2000s to address operational challenges of managing large-scale, complex systems. Google built SRE practices and tools such as **Borg** (cluster management) and **Monarch** (monitoring) to improve service reliability and efficiency.
- **Platform Engineering** — a more recent concept building on the SRE foundation; origins less clear. An extension of DevOps and SRE that focuses on delivering a comprehensive **platform** for product development supporting the whole business perspective.

**Architecture guidance.** They're complementary layers, not competitors: DevOps is the culture/practice of shared dev-ops responsibility; SRE is an engineering discipline that operationalizes reliability (SLOs, error budgets, automation — Google's model); Platform Engineering productizes the underlying tooling so product teams get a paved road / internal developer platform. Adopt in roughly that maturity order — culture first, reliability engineering as scale demands, then a platform to scale the practice across many teams.

Diagram: https://assets.bytebytego.com/diagrams/0172-devops-sre-platform.png

## 17. Dev-to-tester ratio shift

**What it is.** How the developer-to-tester ratio changed from ~1:1 to ~100:1 over ~two decades (inspired by Carlos Arguelles' "The Paradigm Shifts with Different Dev:Test Ratios").

**How it works.**
- **1:1 (~1997)** — software burned onto physical CDs and shipped to customers; waterfall process, certified builds, releases roughly every three years. A shipped bug lived forever until, years later, software could ping the internet for auto-updates.
- **10:1 (~2009)** — release-to-production speed increased sharply; patches within weeks; the agile / iteration-driven movement changed the process. Example: at Amazon, web services are mainly developed and tested by developers, who also handle production issues; testing resources stretched thin (10:1).
- **100:1 (~2020)** — around 2015 Google and Microsoft removed SDET/SETI titles and Amazon slowed SDET hiring. Testing shifted to highly scalable, standardized testing **tools** widely adopted by developers to build their own automated tests; testing knowledge disseminated via education and consulting — enabling the ~100:1 ratio.

**Architecture guidance.** The takeaway for team design: dedicated testers scaled down because faster release cadence + auto-update + standardized test tooling let developers own testing. Invest in test infrastructure and self-service testing tools rather than a separate test org; this is the human-org analog of shifting quality "left" into automated CI pipelines (§8).

Diagram: https://assets.bytebytego.com/diagrams/0170-dev-tester-ratio.png

## 18. Nginx architecture (plus DevOps reading list)

**What it is.** Nginx is a high-performance web server and reverse proxy. Also grouped here: **some-devops-books-i-find-enlightening**, a curated reading list.

**How it works — Nginx.** Follows a **master-worker process model** contributing to stability, scalability, and efficient resource use. The **master process** reads configuration and manages worker processes; **worker processes** handle incoming connections using an **event-driven, non-blocking I/O** model. This architecture lets Nginx excel at: high-performance web serving, reverse proxy & load balancing, content caching, and SSL termination.

**DevOps reading list:**
- **Accelerate** — findings and science behind measuring software delivery performance.
- **Continuous Delivery** — automated architecture management and data migration; key problems and optimal solutions per area.
- **Site Reliability Engineering** — the Google SRE book; full lifecycle of Google's dev/deploy/monitoring and managing the world's biggest systems.
- **Effective DevOps** — improving team coordination.
- **The Phoenix Project** — a novel on effectiveness and communication; frames IT work like manufacturing-plant work needing streamlined workflow.
- **The DevOps Handbook** — product development, QA, IT operations, and information security.

**Architecture guidance — Nginx.** The event-driven non-blocking model is why Nginx handles many concurrent connections with few processes (vs a thread/process-per-connection model) — reach for it as reverse proxy, load balancer, cache, and SSL-termination edge in front of app servers. Tune worker count to CPU cores. The reading list maps to the disciplines in §16 (SRE book), §8/§9 (Continuous Delivery), and §15/§16 (DevOps culture).

Diagrams: https://assets.bytebytego.com/diagrams/0423-why-is-nginx-so-popular.png · https://assets.bytebytego.com/diagrams/0171-dev-ops-books.jpg

---

## Sources (26 files)

1. 9-docker-best-practices-you-must-know.md
2. choose-the-right-database-for-metric-collecting-system.md
3. cicd-pipeline-explained-in-simple-terms.md
4. cicd-simplified-visual-guide.md
5. cloud-native-anti-patterns.md
6. devops-vs-noops.md
7. devops-vs-sre-vs-paltform-engg.md
8. how-does-docker-work.md
9. how-does-terraform-turn-code-into-cloud.md
10. how-to-deploy-services.md
11. kubernetes-deployment-strategies.md
12. kubernetes-periodic-table.md
13. kubernetes-tools-ecosystem.md
14. kubernetes-tools-stack-wheel.md
15. log-parsing-cheat-sheet.md
16. logging-tracing-metrics.md
17. paradigm-shift-how-developer-to-tester-ratio-changed-from-11-to-1001.md
18. push-vs-pull-in-metrics-collecting-systems.md
19. some-devops-books-i-find-enlightening.md
20. the-ultimate-kubernetes-command-cheatsheet.md
21. top-10-k8s-design-patterns.md
22. top-4-kubernetes-service-types-in-one-diagram.md
23. top-5-most-used-deployment-strategies.md
24. top-8-must-know-docker-concepts.md
25. what-is-k8s-kubernetes.md
26. why-is-nginx-so-popular.md

---

## Docker vs. Kubernetes — Which to Use?  _(recovered from pre-migration README, Dec 2023 — dropped, no current guide)_

**What it is** — Clarifies that Docker and Kubernetes solve different problems and are complementary, not either/or.

**How it works** —
- **Docker** — open-source platform to package, distribute, and run applications in isolated containers. Operates at the **individual container level on a single host**. You manually manage each host; networking, security policies, and storage across many related containers get complex.
- **Kubernetes (K8s)** — open-source container **orchestration** platform. Operates at the **cluster level**, managing many containerized apps across many hosts — automating load balancing, scaling, and holding the desired state.

**Architecture guidance** — Docker = containerization + running containers on individual hosts. Kubernetes = managing/orchestrating containers at scale across a cluster. For a single host or local dev, Docker alone suffices; once you run many services across many nodes and need automated scaling/healing/LB, add Kubernetes on top of Docker containers.

Diagram (historical): `images/docker-vs-k8s.jpg`
