# Software Architecture

Deep-dive reference distilled from 24 ByteByteGo system-design-101 guides covering architectural patterns, microservices practice, DDD, design patterns, client-side MV* patterns, OOP, system-design tradeoffs, and OS/runtime foundations. Audience: developers and architects making structural decisions.

## Concept index (18)

1. Software architectural patterns (styles catalog)
2. Layered / hexagonal / plugin / client-server / event-driven detail
3. Microservice architecture anatomy
4. Microservices best practices (build + develop, merged)
5. Production microservice components
6. Is microservices the silver bullet? (limits + Prime Video case)
7. Orchestration vs choreography
8. Database middleware (read-replica routing)
9. Domain-Driven Design (concepts + key terms, merged)
10. Design patterns (GoF catalog + cheat sheet, merged)
11. MVC / MVP / MVVM / MVVM-C / VIPER
12. Object-oriented programming concepts
13. UML class diagrams
14. System design tradeoffs
15. Common system-design problems and solutions
16. Software architect knowledge map
17. Mobile app release process
18. OS/runtime foundations (program execution, Linux boot, IPC)

---

## 1. Software architectural patterns (styles catalog)

**What it is.** A blueprint for how components of a system are structured and interact. Choosing the right pattern is central to solving a problem efficiently and to producing robust, maintainable systems. The `top-5` and `6-patterns` guides plus the "Software Architecture Styles" wheel diagram catalog the major styles.

**How it works.** The styles wheel groups architecture into families. Confirmed from the diagram, the catalog spans: **Layered (n-tier)**, **Microkernel/plugin**, **Microservices**, **Space-Based**, **DDD**, **Event-Driven** (with Mediator and Broker sub-topologies), **Publish-Subscribe**, **Peer-to-Peer**, **Interpreter**, **MVC (Model-View-Controller / MVP)**, **Orchestration**, **CQRS**, and **Data-Centric**. Each solves a recurring structural problem:
- **CQRS** separates read and write operations into distinct data stores, enabling independent scaling and optimization of read vs write workloads.
- **Microkernel** separates a minimal functional core from customer/domain-specific extension parts.
- **Space-Based** resolves data consistency, reliability, and scalability for large distributed systems via virtualized middleware and processing units.
- **Event-Driven** promotes production, detection, consumption of, and reaction to events.

**Architecture guidance.** No single style is universally best; match the style to the dominant problem (scaling reads → CQRS; extensibility → microkernel/plugin; loose coupling → event-driven; distributed scale → microservices/space-based). Use the styles wheel as a fast recall device. Pitfall: adopting a fashionable style (microservices) without the problem that justifies it — see §6.

Diagram: https://assets.bytebytego.com/diagrams/0339-software-architecture-styles.png

---

## 2. Layered / hexagonal / plugin / client-server / event-driven (pattern detail)

**What it is.** The `6-software-architectural-patterns-you-must-know` guide gives concrete tradeoffs for six patterns.

**How it works & guidance (per pattern):**
- **Layered.** Each layer plays a distinct, clear role. *Use when:* you need to build quickly. *Tradeoff:* source code can become unorganized if layering rules aren't enforced.
- **Microservices.** Break a large system into smaller manageable components. *Benefits:* fault tolerant, each component scales individually. *Tradeoff:* increases application complexity.
- **Event-Driven.** Services talk by emitting events that others may or may not consume. *Benefit:* loose coupling. *Tradeoff:* testing individual components is challenging.
- **Client-Server.** Clients and servers communicate over a network. *Use when:* real-time services. *Tradeoff:* servers can be a single point of failure.
- **Plugin-based.** A core system plus independent plugin modules providing specialized functionality. *Use when:* apps expand over time (e.g. IDEs). *Tradeoff:* changing the core is difficult.
- **Hexagonal (ports and adapters).** An abstraction layer protects the app core and isolates it from external integrations for modularity. *Tradeoff:* increased development time and learning curve.

Diagram: https://assets.bytebytego.com/diagrams/0008-6-software-architectural-patterns-you-must-know.png

---

## 3. Microservice architecture anatomy

**What it is.** The reference topology of a typical production microservice system (`what-does-a-typical-microservice-architecture-look-like`).

**How it works.** Request flow, per the diagram:
- **Clients** (Web, Mobile, PC) hit the edge.
- **CDN** — geographically distributed servers holding static content; clients look in CDN first, then progress to backend services.
- **Load Balancer** — distributes incoming traffic across multiple backend services.
- **API Gateway** — single handler for incoming requests, routing them to relevant services; talks to the identity provider and service discovery.
- **Identity Provider** — authentication and authorization for users.
- **Service Registry & Discovery** — services register here; the API gateway looks up services to talk to.
- **Management** — monitors the services (connects to registry/discovery).
- **Microservices** — designed and deployed per domain (Domain A, Domain B), each exposing a REST API and owning **its own database** (DB A, DB B).

**Architecture guidance.** Per-domain database ownership is the load-bearing decision — it enables independent evolution. The gateway + registry pair is what makes dynamic service location work. Pitfall: skipping the gateway forces every client to know service topology.

Diagram: https://assets.bytebytego.com/diagrams/0396-typical-microservice-architecture.png

---

## 4. Microservices best practices (merged: building + developing)

**What it is.** Merged from `9-best-practices-for-building-microservices` and `9-best-practices-for-developing-microservices`. Building a microservices system is extremely hard unless you follow strong principles.

**How it works / the practices:**

*Building (with rationale):*
1. **Design for failure.** A distributed microservices system *will* fail. Tolerate failure at infrastructure, database, and individual-service levels using **circuit breakers, bulkheads, or graceful degradation**.
2. **Build small services.** One thing, done well; never multiple responsibilities at once.
3. **Lightweight communication protocols.** REST, gRPC, or message brokers.
4. **Service discovery.** Consul, Eureka, or Kubernetes Services.
5. **Data ownership.** Each service owns and manages its data to reduce coupling and allow independent evolution.
6. **Resiliency patterns.** Retry policies, caching, rate limiting.
7. **Security at all levels.** The attack surface is large; secure every hop of the communication path.
8. **Centralized logging.** Critical for finding issues across many services.
9. **Containerization.** Docker + Kubernetes for isolated deploy, scaling, and deployment simplicity.

*Developing (checklist):* separate data storage per service; keep code at a similar level of maturity; separate build per service; single responsibility per service; deploy into containers; design **stateless** services; adopt **domain-driven design**; design **micro frontends**; orchestrate microservices.

**Architecture guidance.** Data ownership + single responsibility + stateless design are the trio that keeps services independently deployable. Separate build pipelines prevent one service's release from blocking others. Pitfall: shared databases silently recouple "independent" services.

Diagrams: https://assets.bytebytego.com/diagrams/0019-9-best-practices-for-building-microservices.png · https://assets.bytebytego.com/diagrams/0275-micro-best-practices.png

---

## 5. Production microservice components

**What it is.** The 9 essential building blocks of a production-grade microservice app (`9-essential-components-of-a-production-microservice-application`).

**How it works.**
1. **API Gateway** — unified client entry point; routing, filtering, load balancing.
2. **Service Registry** — details of all services; the gateway discovers services via it (Consul, Eureka, Zookeeper).
3. **Service Layer** — each service serves a specific business function, runs on multiple instances (Spring Boot, NestJS).
4. **Authorization Server** — identity and access control (Keycloak, Azure AD, Okta).
5. **Data Storage** — PostgreSQL, MySQL.
6. **Distributed Caching** — Redis, Couchbase, Memcached for performance.
7. **Async Communication** — Kafka, RabbitMQ.
8. **Metrics Visualization** — services publish metrics to Prometheus; Grafana visualizes.
9. **Log Aggregation** — Logstash aggregates → Elasticsearch stores → Kibana visualizes (the ELK stack).

**Architecture guidance.** This is the production checklist beyond the happy-path topology of §3: observability (metrics + logs), security (authz server), and async decoupling (message broker) are what separate a demo from production. Pitfall: shipping services without centralized metrics/logs makes distributed failures undiagnosable.

Diagram: https://assets.bytebytego.com/diagrams/0020-9-essential-components-of-production-microservice-app.png

---

## 6. Is microservices the silver bullet? (limits + Prime Video case)

**What it is.** Merged from `is-microservice-architecture-the-silver-bullet` and `amazon-prime-video-monitoring-service` — two counterweights to microservices hype.

**How it works.**
*When monolith wins (silver-bullet guide):* real-time gaming and low-latency trading should **not** use microservices because:
- **Latency-sensitive** — gaming needs millisecond latency, trading microsecond; splitting services into separate processes adds unbearable network latency.
- **Stateful in memory** — these apps store state in memory for quick updates (a character's injury must reflect instantly, not 3s later), whereas microservices are usually stateless with state in the database.
- **High-frequency, sticky sessions** — need WebSocket connections and **sticky routing** so requests hit the same running instance.

*Prime Video case study:* the monitoring service analyzes thousands of live streams in real time for defects (block corruption, video freeze, sync problems) via 3 steps — media converter, defect detector, real-time notification. The original **serverless** (AWS Lambda + Step Functions) design was expensive at scale: Step Functions bill per **state transition** (many per second), and passing intermediate data through **S3** between distributed components was costly at high volume. Moving to a **monolith** — deploying media converter and defect detector in the **same process** to avoid network data-passing — cut cost by **90%**.

**Architecture guidance.** Decomposing into distributed microservices has a real cost (network hops, data passing, orchestration billing). Decision cue: if latency budget is sub-millisecond, state must live in memory, or inter-stage data volume is huge, favor monolith/co-located processes. Quotes to anchor the mindset: Werner Vogels — "Building evolvable software systems is a strategy, not a religion"; Adrian Cockcroft — "Serverless First… not Serverless Only."

Diagrams: https://assets.bytebytego.com/diagrams/0278-monolithic-arch-use-cases.jpg · https://assets.bytebytego.com/diagrams/0328-serverless-to-monolithic.jpeg

---

## 7. Orchestration vs choreography

**What it is.** Two ways microservices collaborate (`orchestration-vs-choreography-microservices`).

**How it works.**
- **Choreography** — like a choreographer setting rules, then dancers (services) interact according to them. Services communicate **point-to-point**, invoking and replying to each other directly (per the diagram, Service A↔B↔C↔D all invoke/reply among themselves). It describes the exchange of messages and the rules by which services interact.
- **Orchestration** — a central **orchestrator** is the authority; it invokes and combines services (like a conductor leading musicians), and handles **transaction management** across services. In the diagram all services invoke/reply through the orchestrator hub.

**Architecture guidance.**
*Orchestration benefits:* **Reliability** — built-in transaction management and error handling (choreography's point-to-point fault tolerance is much more complicated); **Scalability** — adding a service only changes the orchestrator's rules, whereas choreography requires modifying every interacting service. Also: services more loosely coupled, domain boundaries defined clearly, test cases confinable to domains.
*Orchestration limits:* **Performance** — extra latency via the central hop; throughput bound to orchestrator capacity; **Single point of failure** — if the orchestrator dies, no services talk, so it must be highly available.
*Choreography drawbacks:* complicated service dependencies (harder debugging/testing), point-to-point comms, complex fault-tolerance.
Real-world orchestrator: **Netflix Conductor**. Decision cue: cross-service transactions and clear domain boundaries → orchestration; maximum decoupling and throughput → choreography (accept the debugging cost).

Diagram: https://assets.bytebytego.com/diagrams/0113-orchestration-vs-choreography-microservices.png

---

## 8. Database middleware (read-replica routing)

**What it is.** A proxy between application and databases that transparently routes reads/writes across a primary and replicas (`database-middleware`). One of two ways to implement the read-replica pattern (the other: embed routing logic in application code).

**How it works.** The middleware sits between app and DB servers, routing based on rules (user, schema, statement). Flow: Order Service sends queries to the middleware instead of the DB directly → middleware routes **writes to the primary** (replicated to two replicas) → **reads** (order details, order history) also flow through the middleware. It uses the standard **MySQL network protocol**.

**Architecture guidance.**
*Pros:* simplified app code (app is unaware of DB topology); better compatibility — any MySQL-compatible client connects easily, easing migration.
*Cons:* increased system complexity (the middleware itself is complex and needs a **high-availability** setup since all queries pass through it — otherwise a SPOF); an extra layer adds network latency, so it must be high-performance.
Decision cue: choose middleware when you want to keep application code topology-agnostic; choose in-app routing when you want to avoid the extra hop/HA burden.

Diagram: https://assets.bytebytego.com/diagrams/0276-middleware-png.png

---

## 9. Domain-Driven Design (merged: 8 concepts + key terms)

**What it is.** Merged from `8-key-concepts-in-ddd` and `key-terms-in-domain-driven-design`. DDD (Eric Evans, *"Domain-Driven Design: Tackling Complexity in the Heart of Software"*) drives software design through **domain modeling**, using a **unified/ubiquitous language** as the bridge across business domains.

**How it works — the building blocks:**

*Composition of domain objects:*
- **Entity** — a domain object with an **ID and life cycle** (e.g. Order).
- **Value Object** — a domain object **without ID**; describes a property of an Entity (e.g. Address with region/province). Disposable; expresses a collection of fields.
- **Aggregate** — a cluster of related Entities and Value Objects bounded together by an **Aggregate Root** (itself an entity); treated as a single unit for data changes and is the **unit of storage**.

*Life cycle:*
- **Repository** — stores and loads the Aggregate (persistence).
- **Factory** — handles creation of the Aggregate.

*Behavior:*
- **Domain Service** — orchestrates multiple Aggregates / processes business flow.
- **Domain Event** — a description of what happened to an Aggregate; published publicly so others can consume and reconstruct it.

**The 8-concepts workflow** (from the rich diagram): (1) **DDD** maps a Business Domain *Problem Space* (Product/Sales/Customer) to a Software *Solution Space* (Order/Product/User services). (2) **Model thinking** climbs Data→Information→Knowledge→Wisdom to represent business entities as **Model in Code**. (3) **Identify boundaries** — User Context, Product Context, Order Context (bounded contexts). (4) **Identify aggregation** — group entities to (a) ensure business consistency, (b) reduce coupling. (5) **Entity vs Value Object** — aggregate root leads objects; entity = normal object *with* ID, value object = *without* ID. (6) **Manipulate models** via Factory (create), Service (business flow), Repository (persistence). (7) **Layered architecture** — Presentation (JSP/REST API/WebSocket) → Application (Admin console/Mall App) → Domain (User/Product/Order services) → Infrastructure (DB/Redis/S3 clients). (8) **Domain modeling** via Event Storming and Object Modeling in Color, driven by use cases (Search/Create Order, Make Payment).

**Architecture guidance.** Start from business use cases (Event Storming), define bounded contexts, then model aggregates around consistency needs. The aggregate is your transactional and storage unit — get its boundaries right and coupling drops. Layer the code so domain logic stays free of infrastructure. Pitfall: modeling anemic entities (data with no behavior) defeats DDD's purpose.

Diagrams: https://assets.bytebytego.com/diagrams/0011-8-key-concepts-in-ddd.png · https://assets.bytebytego.com/diagrams/0163-ddd.png

---

## 10. Design patterns (merged: 18-pattern catalog + cheat sheet)

**What it is.** Merged from `18-key-design-patterns-every-developer-should-know` and `design-patterns-cheat-sheet-part-1-and-part-2`. Patterns are reusable solutions to common design problems — blueprints for better software structure.

**How it works — the catalog** (mnemonic → intent):

*Creational:*
- **Abstract Factory** (Family Creator) — makes groups of related items.
- **Builder** (Lego Master) — builds objects step by step, separating construction from representation.
- **Prototype** (Clone Maker) — creates copies of fully prepared examples.
- **Singleton** (One and Only) — a class with exactly one instance.
- **Factory** — (cheat sheet) creational instantiation without exposing concrete classes.

*Structural:*
- **Adapter** (Universal Plug) — connects incompatible interfaces so a client can use them as expected.
- **Bridge** (Function Connector) — decouples an abstraction from its implementation so they vary independently.
- **Composite** (Tree Builder) — tree structures where individual objects and compositions are treated uniformly.
- **Decorator** (Customizer) — adds features to objects without changing their core.
- **Facade** (One-Stop-Shop) — one simplified interface over a complex subsystem.
- **Flyweight** (Space Saver) — minimizes memory by sharing as much as possible among many similar objects.
- **Proxy** (Stand-In / Middle Man) — a placeholder controlling access to another object (lazy init, access control, logging).

*Behavioral:*
- **Chain of Responsibility** (Request Relay) — passes a request along a chain until one handler handles it.
- **Command** (Task Wrapper) — turns a request into an object ready for action.
- **Iterator** (Collection Explorer) — accesses collection elements one by one.
- **Mediator** (Communication Hub) — simplifies interactions between classes.
- **Memento** (Time Capsule) — captures and restores an object's state.
- **Observer** (News Broadcaster) — defines one-to-many dependency; subject notifies observers of state changes.
- **Visitor** (Skillful Guest) — adds new operations to a class without altering it.
- **State** — (cheat sheet) alters object behavior when internal state changes, encapsulating state-specific logic.
- **Strategy** — (cheat sheet) defines a family of interchangeable algorithms so the algorithm varies independently of clients.

**Architecture guidance.** Reach for a pattern when you recognize its problem, not to decorate code. Structural patterns (Adapter/Facade/Proxy) tame integration and legacy boundaries; behavioral (Observer/Strategy/State) tame changing logic; creational (Factory/Builder/Singleton) tame instantiation. Pitfall: over-applying patterns adds indirection without payoff — the cheat sheet's UML shows each pattern's minimum collaborators; don't exceed them.

Diagrams: https://assets.bytebytego.com/diagrams/0032-oo-patterns-you-should-know.png · https://assets.bytebytego.com/diagrams/0167-design-patterns-cheat-sheet-part-2.png

---

## 11. MVC / MVP / MVVM / MVVM-C / VIPER

**What it is.** Client-side (iOS/Android app) architecture patterns that separate the View from the Model, introduced successively to overcome earlier patterns' limitations (`mvc-mvp-mvvm-viper-patterns`). MVC is ~50 years old. Every pattern has a **View** (displays content, receives input); most have a **Model** (business data); the "translator" (controller/presenter/view-model) mediates between them and can be complex to write.

**How it works** (wiring, from the diagram):
- **MVC** — View notifies Controller; Controller updates Model; Model → View via "get data"; user → View. Controller and View are coupled.
- **MVP** — View ↔ Presenter (notify/update); Presenter ↔ Model (update / get data). Presenter fully mediates; View is passive.
- **MVVM** — View ↔ ViewModel via **data binding** and notify; ViewModel ↔ Model (update/notify). Binding removes manual View updates.
- **MVVM-C** — MVVM plus a **Coordinator** that controls navigation/flow between the View+ViewModel units.
- **VIPER** — View, Interactor, Presenter, Entity, Router. View ↔ Presenter (data binding/notify); Presenter ↔ Interactor (update/notify); **Router** manages navigation; **Entity** (the model role) is managed by/notifies the Interactor. Most decomposed, most boilerplate.

**Architecture guidance.** Complexity increases left to right (MVC → VIPER). Decision cue: simple screens → MVC/MVP; data-binding UI frameworks → MVVM; large teams/complex navigation needing testability and separation → VIPER (accept its boilerplate). MVVM-C when MVVM is right but navigation logic bloats the ViewModel. Pitfall: VIPER on a trivial app is over-engineering; MVC on a huge app produces "massive view controllers."

Diagram: https://assets.bytebytego.com/diagrams/0143-client-arch-patterns.png

---

## 12. Object-oriented programming concepts

**What it is.** The 8 core OOP concepts (`8-key-oop-concepts-every-developer-should-know`). OOP dates to the 1960s, took off in the 1990s with Java and C++. It lets you create blueprints (classes) for digital objects that communicate to produce behavior — a well-organized toolbox vs a jumbled drawer.

**How it works** (concept → tag → definition, from the diagram):
- **Class** (*Template*) — a blueprint for creating objects, encapsulating data and the methods that operate on it.
- **Object** (*Instance*) — an instance of a class, embodying the data and methods defined in the class.
- **Encapsulation** (*Data hiding*) — bundling data and the methods operating on it within a single unit (a class).
- **Inheritance** (*Code reusability*) — a class inherits attributes and methods from another class.
- **Polymorphism** (*Multiple forms*) — one interface/method used across different data types and classes.
- **Association** (*has-a*) — one class uses another; no dependency/ownership between them.
- **Aggregation** (*Whole-part*) — a group/body composed of distinct parts, but with **no lifetime ownership** of the parts.
- **Composition** (*Ownership*) — an object of one class **owns** objects of another and is responsible for their lifetime.

**Architecture guidance.** The association/aggregation/composition distinction is the load-bearing modeling decision: composition = the part dies with the whole; aggregation = the part outlives it; association = mere usage. Get this right and object lifecycles and cascade-delete semantics fall out naturally. Prefer composition over inheritance for reuse to avoid rigid hierarchies (inheritance couples subclass to superclass internals).

Diagram: https://assets.bytebytego.com/diagrams/0294-oo-concepts.png

---

## 13. UML class diagrams

**What it is.** The industry-standard way to visualize a system's design; class diagrams are the most common (`a-cheatsheet-for-uml-class-diagrams`).

**How it works — the elements:**
- **Class** — blueprint defining an object's properties and behavior.
- **Attributes** — the data fields of the class.
- **Methods** — the behavior a class can perform.
- **Interface** — a contract of methods that implementing classes must provide.
- **Enumeration** — a special type defining a set of named values (e.g. product category, months).
- **Relationships** — how classes relate: **Association**, **Aggregation**, **Composition**, **Inheritance**, **Implementation**.

**Architecture guidance.** The relationship arrows map directly to OOP semantics (§12): composition (filled diamond) for owned lifetimes, aggregation (hollow diamond) for shared, inheritance/implementation for is-a/contract. Use class diagrams to communicate structure before coding and to read the design-pattern cheat sheets (§10), whose UML uses exactly these relationships.

Diagram: https://assets.bytebytego.com/diagrams/0399-a-cheatsheet-for-uml-class-diagrams.png

---

## 14. System design tradeoffs

**What it is.** Ten tradeoffs you cannot ignore (`10-system-design-tradeoffs-you-cannot-ignore`) — "if you don't know trade-offs, you don't know system design."

**How it works / the tradeoffs:**
1. **Vertical vs Horizontal Scaling** — add resources (CPU/RAM) to one server vs add more servers to the pool.
2. **SQL vs NoSQL** — tables of rows/columns vs flexible schema.
3. **Batch vs Stream Processing** — collect and process all at once (daily billing) vs process in real time (fraud detection).
4. **Normalization vs Denormalization** — split into related tables so each fact is stored once vs combine into fewer tables for query performance.
5. **Consistency vs Availability** — always the most recent data vs always up and running even when parts fail.
6. **Strong vs Eventual Consistency** — updates reflected immediately vs delayed before propagating across nodes.
7. **REST vs GraphQL** — gather data across multiple endpoints vs efficient specific queries at higher design cost.
8. **Stateful vs Stateless** — remembers past interactions vs does not.
9. **Read-Through vs Write-Through Cache** — loads from DB on cache miss vs writes to cache and storage simultaneously.
10. **Sync vs Async Processing** — tasks one after another vs tasks run in background without waiting.

**Architecture guidance.** Each row is a decision cue driven by workload: read-heavy + latency-tolerant → denormalize, cache, eventual consistency; correctness-critical → strong consistency (accept availability hit, per CAP); spiky/independent work → async + horizontal scale + stateless. There is no free lunch — every choice trades one property for another.

Diagram: https://assets.bytebytego.com/diagrams/0026-10-system-design-trade-offs-you-cannot-ignore.png

---

## 15. Common system-design problems and solutions

**What it is.** Eight recurring problems in large-scale production systems and their standard fixes (`8-common-system-design-problems-and-solutions`).

**How it works — problem → solution:**
1. **Read-heavy system** → caching for faster reads.
2. **High-write traffic** → async workers to process writes; databases powered by **LSM-Trees**.
3. **Single point of failure** → redundancy and failover for critical components (e.g. databases).
4. **High availability** → load balancing to route to healthy instances; database replication for durability and availability.
5. **High latency** → a CDN to reduce latency.
6. **Handling large files** → block storage and object storage.
7. **Monitoring and alerting** → centralized logging (e.g. the **ELK stack**).
8. **Slower database queries** → proper indexes; **sharding** to scale horizontally.

**Architecture guidance.** This is a diagnostic lookup table: identify the dominant symptom (read vs write pressure, latency, availability, query slowness) and apply the mapped remedy. Several remedies (caching, replication, sharding, CDN) are the concrete realizations of the tradeoffs in §14.

Diagram: https://assets.bytebytego.com/diagrams/0010-common-system-design-problems-and-solutions.png

---

## 16. Software architect knowledge map

**What it is.** The essential skill areas for becoming a software architect (`the-ultimate-software-architect-knowledge-map`) — a career/learning roadmap.

**How it works — the eight areas:**
- **Master a programming language** — 1–2 deeply (Java, Python, Golang, JavaScript).
- **Tools** — GitHub, Jenkins, Jira, ELK, Sonar.
- **Design principles** — OOP, Clean Code, TDD, DDD, CAP Theorem, MVC, ACID, GoF patterns.
- **Architectural principles** — Microservices, Publish-Subscribe, Layered, Event-Driven, Client-Server, Hexagonal.
- **Platform knowledge** — containers, orchestration, cloud, serverless, CDN, API Gateways, distributed systems, CI/CD.
- **Data & analytics** — SQL/NoSQL, Kafka streaming, object storage, data migration, OLAP.
- **Networking & security** — DNS, TCP, TLS, HTTPS, encryption, JWT, OAuth, credential management.
- **Supporting skills** — decision-making, stakeholder management, communication, estimation, leadership.

**Architecture guidance.** Use as a self-assessment checklist. Note it cross-references nearly every other concept in this doc (DDD §9, patterns §10, MVC §11, OOP §12, tradeoffs §14). The non-technical "supporting skills" are called out deliberately — architecture is as much communication and decision-making as it is design.

Diagram: https://assets.bytebytego.com/diagrams/0118-the-ultimate-software-architect-knowledge-map.png

---

## 17. Mobile app release process

**What it is.** The end-to-end journey of shipping a mobile app, which differs from conventional software release (`how-to-release-a-mobile-app`).

**How it works — the seven stages:**
1. **Registration & Development** — enroll in Apple Developer Program and Google Play Console; code with platform tools (Swift/Obj-C for iOS, Java/Kotlin for Android).
2. **Build & Test** — compile binaries, run tests on both platforms, create a release candidate.
3. **QA** — internal testing (dogfooding), external beta testing for feedback, regression testing for stability.
4. **Internal approvals** — stakeholder sign-off, compliance with app-store guidelines and regulations, security approvals for user data/privacy.
5. **App Store Optimization (ASO)** — optimize metadata (titles, descriptions, keywords), design compelling screenshots/icons, prepare release notes.
6. **App submission** — submit iOS via App Store Connect, Android via Google Play Console; both may request issue resolution.
7. **Release** — on approval, set a coordinated launch date across both platforms.

**Architecture guidance.** The store-review gate and dual-platform coordination are what distinguish mobile from server releases — there's no instant rollback of a shipped binary, so QA (stage 3) and approvals (stage 4) carry more weight. ASO is a first-class release concern, not an afterthought.

Diagram: https://assets.bytebytego.com/diagrams/0228-how-to-release-a-mobile-app.png

---

## 18. OS/runtime foundations (program execution · Linux boot · IPC)

**What it is.** Merged from `how-do-computer-programs-run`, `linux-boot-process-explained`, and `how-do-processes-talk-to-each-other-on-linux` — the substrate every architecture runs on.

**How it works.**

*How programs run:* User initiates via GUI (double-click) → OS **preloads** the executable file (located via the file system, loaded into memory) → **dependency resolution** loads shared libraries (DLLs) → OS **allocates memory** → the **runtime environment** initializes (e.g. JVM, .NET) → the entry point (`main`) is called; the CPU executes instructions stored in memory (**Von Neumann architecture**) → on completion or user termination, **cleanup** closes file descriptors, frees network resources, and returns memory.

*Linux boot process (8 steps):* (1) power on → BIOS/UEFI firmware loads from non-volatile memory, runs POST; (2) detects CPU, RAM, storage; (3) selects a boot device (hard drive, network server, CD-ROM); (4) runs the boot loader (**GRUB**), offering an OS/kernel menu; (5) kernel ready → switch to user space, kernel starts **systemd** as the first user-space process (manages processes/services, probes hardware, mounts filesystems, runs desktop environment); (6) systemd activates the `default.target` unit; (7) runs startup scripts and configures the environment; (8) login window presented — system ready.

*IPC on Linux (5 mechanisms):*
- **Pipe** — unidirectional byte stream connecting one process's stdout to another's stdin.
- **Message Queue** — one or more processes write messages read by one or more readers.
- **Signal** — oldest Unix IPC; generated by kernel, keyboard interrupt, or error (e.g. Ctrl+C → SIGINT); a fixed set of defined signals.
- **Semaphore** — a memory location tested and set by multiple processes; a process may sleep until another changes its value (synchronization).
- **Shared Memory** — memory mapped into multiple processes' virtual address spaces; processes detach when done.

**Architecture guidance.** These explain *why* co-locating components (Prime Video §6) avoids network cost — in-process shared memory beats cross-process/network data passing. Choosing an IPC mechanism is itself an architecture decision: pipes/queues for streaming/decoupled flow, shared memory for high-throughput low-latency, semaphores/signals for coordination. The Von Neumann/memory model underpins why stateful in-memory designs (§6) are fast.

Diagrams: https://assets.bytebytego.com/diagrams/0218-how-do-computer-programs-run.png · https://assets.bytebytego.com/diagrams/0213-linux-boot-process-explained.png · https://assets.bytebytego.com/diagrams/0234-inter-process-communication.png

---

## Sources (24 files)

1. 10-system-design-tradeoffs-you-cannot-ignore.md
2. 18-key-design-patterns-every-developer-should-know.md
3. 6-software-architectural-patterns-you-must-know.md
4. 8-common-system-design-problems-and-solutions.md
5. 8-key-concepts-in-ddd.md
6. 8-key-oop-concepts-every-developer-should-know.md
7. 9-best-practices-for-building-microservices.md
8. 9-best-practices-for-developing-microservices.md
9. 9-essential-components-of-a-production-microservice-application.md
10. a-cheatsheet-for-uml-class-diagrams.md
11. amazon-prime-video-monitoring-service.md
12. database-middleware.md
13. design-patterns-cheat-sheet-part-1-and-part-2.md
14. how-do-computer-programs-run.md
15. how-do-processes-talk-to-each-other-on-linux.md
16. how-to-release-a-mobile-app.md
17. is-microservice-architecture-the-silver-bullet.md
18. key-terms-in-domain-driven-design.md
19. linux-boot-process-explained.md
20. mvc-mvp-mvvm-viper-patterns.md
21. orchestration-vs-choreography-microservices.md
22. the-ultimate-software-architect-knowledge-map.md
23. top-5-software-architectural-patterns.md
24. what-does-a-typical-microservice-architecture-look-like.md

---

## Microservice Tech Stack (dev + production)  _(recovered from pre-migration README, Dec 2023 — dropped, no current guide)_

**What it is** — A reference tech stack for microservices, split by lifecycle phase (pre-production vs production).

**How it works** —
**Pre-Production:**
- *Define API* — contract between frontend and backend (Postman or OpenAPI).
- *Development* — Node.js/React frontend; Java/Python/Go backend; update API-gateway config to match API definitions.
- *Continuous Integration* — JUnit + Jenkins for automated testing; code packaged into a Docker image, deployed as microservices.

**Production:**
- *Load balancer* — NGINX; *CDN* — Cloudflare.
- *API Gateway* — Spring Boot gateway; Eureka/Zookeeper for service discovery.
- *Deployment* — cloud (AWS / Azure / GCP).
- *Cache & search* — Redis (key-value cache), Elasticsearch (full-text search).
- *Communication* — Kafka messaging or RPC for service-to-service.
- *Persistence* — MySQL/PostgreSQL (relational), Amazon S3 (object store), Cassandra (wide-column when needed).
- *Management & monitoring* — Prometheus, Elastic Stack, Kubernetes.

**Architecture guidance** — Use as a checklist of concerns any microservice platform must answer (contract, CI, gateway, discovery, cache, search, messaging, persistence, observability), not a mandate of specific tools.

Diagram (historical): `images/microservice-tech.jpeg`
