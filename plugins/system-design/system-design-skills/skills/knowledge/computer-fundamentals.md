# Computer Fundamentals

Deep-dive reference for networking, operating-system, and SQL fundamentals distilled from ByteByteGo's system-design-101 guides. Audience: developers who need actionable, decision-oriented knowledge, not textbook theory.

## Concept index

12 concepts:

1. OSI Model (encapsulation / de-encapsulation)
2. DNS Lookup (how resolution works)
3. DNS Record Types
4. Network Protocols (8 popular)
5. TCP vs UDP (via reliable UDP in gaming)
6. UDP Use Cases
7. IPv4 vs IPv6
8. Paging vs Segmentation
9. Deadlock
10. Process vs Thread
11. Visualizing a SQL Query (logical execution order)
12. Learning SQL (component map)

---

## 1. OSI Model

**What it is.** A 7-layer conceptual model describing how data moves from an application on Device A, across a network, to an application on Device B. Layers, top (7) to bottom (1): Application, Presentation, Session, Transport, Network, Data Link, Physical.

**How it works.** Data is *encapsulated* on the sender (steps 1–5) and *de-encapsulated* on the receiver (steps 6–10) — a mirror-image reversal. On the sender, each layer adds its own header:

- **Step 1 — Application (L7):** HTTP header added to the raw data. (Protocols here: SMTP, HTTP, FTP, HTTPS, P2P, DNS.)
- **Step 2 — Transport (L4):** A TCP or UDP header is added, producing a **TCP Segment / UDP Packet**. The header carries source port, destination port, and sequence number.
- **Step 3 — Network (L3):** An IP header is added, producing an **IP Datagram**. Header carries source/destination IP addresses and datagram sequence order. (Protocols: IP, ICMP, IPSec.)
- **Step 4 — Data Link (L2):** A MAC header is added, producing a **Frame**. Header carries source/destination MAC addresses, frame control, sequence control. (Protocols: ARP, VLAN, STP.)
- **Step 5 — Physical (L1):** The frame is transmitted as binary **bits** (`10010111...`) over the medium (hubs, fiber).

Presentation (L6) handles formats like JPEG, MPEG, IMAP; Session (L5) handles RPC/sockets. On receipt, Device B strips headers layer by layer until it can read the original data.

**Why it matters / when it applies.** The layering exists so each layer focuses only on its own responsibility and reads only its own header — no layer needs to understand the data from the layer above. This is the mental model for reasoning about *where* a problem lives: a port issue is L4, a routing/IP issue is L3, a MAC/switching issue is L2, a cabling/signal issue is L1. Decision cue: match the symptom to the header that would carry the relevant addressing.

Diagram: https://assets.bytebytego.com/diagrams/0295-osi-model.jpeg

---

## 2. DNS Lookup

**What it is.** DNS is the internet's address book: it translates human-readable domain names (google.com) to machine-readable IP addresses (142.251.46.238). For scalability, DNS servers form a hierarchical tree.

**How it works.** Three server tiers:

- **Root name server (`.`)** — stores IPs of TLD name servers. 13 logical root servers globally.
- **TLD name server** — stores IPs of authoritative name servers. Types: generic (.com, .org), country-code (.us), test (.test).
- **Authoritative name server** — provides the actual answer. Registered via a registrar (GoDaddy, Namecheap).

The lookup (8 steps):
1. Browser sends the domain to the **DNS resolver**.
2. Resolver queries a **root** name server.
3. Root responds with the address of the relevant **TLD** server (`.com`).
4. Resolver queries the **.com TLD** server.
5. TLD responds with the IP of the domain's **authoritative** name server.
6. Resolver queries the authoritative name server.
7. Authoritative server returns the IP for google.com.
8. Resolver returns the IP (142.251.46.238) to the browser.

**Why it matters / when it applies.** DNS lookups average 20–120 ms (per YSlow) — a real page-load cost, which is why DNS caching (browser, OS, resolver) and prefetch matter for performance. The resolver does the iterative walking; the client makes one request. Decision cue: unexplained latency on first connect to a new host is often the uncached resolution chain.

Diagram: https://assets.bytebytego.com/diagrams/0176-dns-look-up.png

---

## 3. DNS Record Types

**What it is.** The 8 most common record types stored in DNS.

**How it works.**

- **A (Address):** maps a domain to an **IPv4** address. Most essential record.
- **AAAA:** like A but maps to an **IPv6** address.
- **CNAME (Canonical Name):** aliases one domain to another; common for subdomains pointing to a main domain while hiding the real name.
- **PTR:** reverse lookup — maps an IP back to a domain name; used to verify server authenticity.
- **MX (Mail Exchange):** directs email to the correct mail server.
- **NS (Name Server):** specifies the authoritative DNS servers for the domain; directs queries onward.
- **SRV (Service):** specifies a host **and port** for services like VoIP; used alongside A records.
- **TXT (Text):** arbitrary human-readable text; used for verification records like SPF for email security.

**Why it matters / when it applies.** Decision cues: point a subdomain at another host → CNAME; support IPv6 clients → add AAAA alongside A; set up email → MX (delivery) + TXT (SPF/verification); delegate a zone → NS; service discovery with ports → SRV; email-server reputation/verification → PTR.

Diagram: https://assets.bytebytego.com/diagrams/0175-dns-record-types-you-should-know.png

---

## 4. Network Protocols (8 popular)

**What it is.** Standard methods for transferring data between two computers on a network.

**How it works.**

- **HTTP:** client-server protocol for fetching resources (e.g., HTML). Foundation of Web data exchange. Runs over a TCP connection (HTTP REQ / HTTP RESP). Use: web browsing.
- **HTTP/3:** next major HTTP revision, runs on **QUIC** — a transport designed for mobile-heavy usage that relies on **UDP** instead of TCP, enabling faster page responsiveness. VR apps (high bandwidth) benefit from migrating to HTTP/3. Use: IoT, virtual reality.
- **HTTPS:** extends HTTP with encryption. Handshake exchanges public key → session key → encrypted data over TCP. Use: secure web browsing.
- **WebSocket:** full-duplex communication over TCP (established via an HTTP Upgrade). Enables the server to **push** data rather than the client always **pulling** (unlike REST). Use: live chat, real-time data transmission, online gaming, stock trading, messaging.
- **TCP:** reliable delivery of packets across the internet via a 3-way handshake (SYN → SYN+ACK → ACK). Many application-layer protocols build on it. Use: web browsing, email protocols.
- **UDP:** sends packets directly to a target with a simple REQUEST/RESPONSE, **no connection established first**. Used in time-sensitive comms where dropping the occasional packet beats waiting. Use: video conferencing, voice/video traffic.
- **SMTP:** standard protocol to transfer email between users. Sender → SMTP Server → receiver. Use: sending/receiving email.
- **FTP:** transfers files between client and server using **separate** control and data channels. Use: upload/download files.

**Why it matters / when it applies.** Decision cues: need server-push/real-time → WebSocket; need reliability/ordering → TCP; need lowest latency and can tolerate loss → UDP; mobile-heavy or want to avoid TCP head-of-line blocking → HTTP/3/QUIC; anything over the public web → HTTPS, not HTTP.

Diagram: https://assets.bytebytego.com/diagrams/0292-explaining-8-popular-network-protocols-in-1-diagram.png

---

## 5. TCP vs UDP (Reliable UDP in online gaming)

**What it is.** Online games commonly use **RUDP (Reliable UDP)** — a reliability mechanism layered on top of UDP to get **much lower latency than TCP** while still guaranteeing accuracy and eventually-synchronized state.

**How it works.** Example: a shooter where characters A, B, C fire in sequence, and the server transmits state to the client.

- **Steps 1–2:** A fires → packet 0 sent → client receives, marks packet 0 **delivered**, and ACKs the server.
- **Step 3:** B fires → packet 1 is **lost** in transmission.
- **Steps 4–5:** C fires → packet 2 sent. The last successfully delivered packet was 0, so the client knows packet 1 is missing; it **buffers** packet 2 (does not apply it yet) and ACKs reception of packet 2.
- **Steps 6–7:** The server, not having received an ACK for packet 1, times out and **resends** packet 1. On arrival, packet 1 and the buffered packet 2 both become **delivered** (order restored). Client ACKs packet 1; nothing remains buffered.

**Why it matters / when it applies.** This is the crux of TCP vs UDP: TCP gives you ordering and reliability but its retransmission/ordering machinery adds latency (and head-of-line blocking). Raw UDP is fast but lossy and unordered. RUDP lets a game choose *which* reliability guarantees it needs (buffer + selective resend) without paying full TCP latency. Decision cue: real-time interactive systems where both low latency **and** eventual correctness matter — build reliability into the app layer over UDP rather than accepting TCP's latency.

Diagram: https://assets.bytebytego.com/diagrams/0315-reliable-udp.png

---

## 6. UDP Use Cases

**What it is.** Where UDP's simplicity, speed, and low overhead (vs TCP) win. Top 4:

**How it works / applies.**

- **Live video streaming (VoIP & video conferencing):** lower overhead and tolerance for packet loss; real-time comms benefit from reduced latency vs TCP.
- **DNS:** queries typically use UDP for speed and light weight. DNS *can* fall back to TCP for large responses or zone transfers, but most queries go over UDP.
- **Market data multicast:** in low-latency trading, UDP efficiently delivers market data to **multiple recipients simultaneously**.
- **IoT:** small packets exchanged between devices where UDP's minimal overhead fits constrained devices.

**Why it matters / when it applies.** Decision cue: choose UDP when latency and overhead dominate and occasional loss is acceptable or handled at the app layer; note that "small request/response" (DNS), "one-to-many" (multicast), and "constrained device" (IoT) are all recurring UDP-favoring shapes.

Diagram: https://assets.bytebytego.com/diagrams/0044-top-4-udp-use-cases.png

---

## 7. IPv4 vs IPv6

**What it is.** The transition from IPv4 to IPv6, driven mainly by the need for more addresses plus simpler network management.

**How it works.**

- **Format & length:** IPv4 is **32-bit**, shown as four dotted decimals (e.g., `192.168.0.12`), giving ~4.3 billion addresses — increasingly insufficient. IPv6 is **128-bit**, shown as eight groups of four hex digits separated by colons (e.g., `50B3:F200:0211:AB00:0123:4321:6571:B000`), giving vastly more addresses.
- **Header:** IPv4's header is more complex — header length, service type, total length, identification, flags, fragment offset, TTL, protocol, header checksum, source/dest IPs, and options. IPv6's header is **fixed at 40 bytes**, moving less-used fields into optional **extension headers**; main fields are version, traffic class, flow label, payload length, next header, hop limit, source/dest addresses. The simplification speeds packet processing.
- **Coexistence — Dual Stack:** run IPv4 and IPv6 simultaneously on the same devices, allowing communication in either protocol depending on destination availability/compatibility. Considered one of the best approaches for a smooth transition.

**Why it matters / when it applies.** Decision cue: address exhaustion and simpler/faster header processing are the drivers to adopt IPv6; dual stack is the standard migration path so you don't have to cut over all at once.

Diagram: https://assets.bytebytego.com/diagrams/0236-ipv4-vs-ipv6.png

---

## 8. Paging vs Segmentation

**What it is.** Two memory-management schemes for mapping a process's logical address space onto physical memory.

**How it works.**

**Paging** — divides the process address space into **fixed-size** blocks called **pages** and physical memory into fixed-size blocks called **frames**; no contiguous physical allocation needed. Address translation (3 steps):
1. Logical address (from CPU) splits into a **page number** and a **page offset** (per the diagram, e.g. 3-bit page number + 10-bit offset).
2. Page number indexes the **page table** to find the corresponding **frame number** (e.g. P0→F2, P1→F0...).
3. Frame number + page offset = physical address.
Advantages: eliminates external fragmentation, simplifies allocation, supports efficient swapping / virtual memory.

**Segmentation** — divides memory into **variable-sized segments** aligned to a program's logical divisions (functions, objects, data arrays). Address translation (3 steps):
1. Logical address = **segment number** + **offset**.
2. Segment number indexes the **segment table**, which stores a **base address** and a **limit** for each segment.
3. Base address + offset = physical address — **but** the offset is first checked against the segment's limit: if `offset < limit` → compute physical address; if **not**, the hardware raises a **trap** (protection fault). (This bounds check is visible in the diagram and is the mechanism behind segment-level protection.)
Advantages: logical separation of program parts, easier protection/sharing of segments, simpler management of growing data structures.

**Why it matters / when it applies.** Decision cue: paging's fixed blocks kill external fragmentation and make swapping uniform, but pages don't correspond to logical program units. Segmentation matches program semantics (enabling per-segment protection and sharing) but reintroduces variable-size allocation. The segment limit check is what makes out-of-bounds access trap rather than silently corrupt memory.

Diagram: https://assets.bytebytego.com/diagrams/0269-memory-allocation-paging-vs-segmentation.png

---

## 9. Deadlock

**What it is.** A state where two or more transactions each wait for the other to release locks on needed resources, so none can proceed and all wait indefinitely.

**How it works.**

**Coffman conditions** (Edward G. Coffman, Jr., 1971) — all four must hold **simultaneously** for a deadlock:
1. **Mutual Exclusion**
2. **Hold and Wait**
3. **No Preemption**
4. **Circular Wait**

**Prevention:**
- **Resource ordering:** impose a total ordering on resource types; require each process to request resources in strictly increasing order (breaks circular wait).
- **Timeouts:** roll back a process that holds resources too long.
- **Banker's Algorithm:** a deadlock-*avoidance* algorithm that simulates resource allocation and grants a request only if it leaves the system in a safe state.

**Recovery:**
- **Selecting a victim:** modern DBMSs and OSs detect deadlocks and pick a victim to abort; criteria (often configurable) include resource utilization, transaction priority, cost of rollback.
- **Rollback:** roll back the whole transaction or just enough to break the cycle; rolled-back transactions can be auto-restarted by the DBMS.

**Why it matters / when it applies.** Decision cue: break any one Coffman condition to eliminate deadlock — resource ordering (kills circular wait) is the most practical for application code. At the DB layer, expect the engine to detect-and-victimize, so write transactions that are safe to retry after rollback.

Diagram: https://assets.bytebytego.com/diagrams/0411-what-is-a-deadlock.png

---

## 10. Process vs Thread

**What it is.** The distinction between a program, a process, and a thread.

**How it works.**

- **Program:** an executable file — a set of instructions **passively stored on disk**. One program can spawn multiple processes (e.g., Chrome creates a separate process per tab).
- **Process:** a program **in execution** — loaded into memory (RAM) and active. Requires resources: registers, program counter, stack. A process can have one or more threads.
- **Thread:** the **smallest unit of execution** within a process (e.g., in MS Word, one thread does spell-check while another inserts text).

Relationship (from the diagram): program on **Disk** (instructions 1..n) → loaded into **RAM** as one or more **processes** → each process contains one or more **threads**.

**Main differences:**
- Processes are usually **independent**; threads are subsets of a process.
- Each process has its **own memory space**; threads in the same process **share** memory.
- A process is **heavyweight** — slower to create and terminate.
- **Context switching** between processes is more expensive.
- **Inter-thread communication** is faster than inter-process.

**Why it matters / when it applies.** Decision cues: need isolation/fault-containment (a crash shouldn't take down siblings) → separate processes (Chrome's per-tab model); need cheap concurrency and fast shared-memory communication → threads, accepting that a shared address space means data races and the need for synchronization.

Diagram: https://assets.bytebytego.com/diagrams/0304-program-process-thread.png

---

## 11. Visualizing a SQL Query (logical execution order)

**What it is.** How a database executes a SQL statement, and — critically — the **logical order** in which clauses are evaluated, which differs from the order you write them.

**How it works.** Execution steps the DB performs:
1. **Parse** the statement and check validity.
2. **Transform** it into an internal representation (e.g., relational algebra).
3. **Optimize** the representation and build an **execution plan** that uses index information.
4. **Execute** the plan and return results.

The diagram makes explicit the **logical clause order** (which is *not* the written order `SELECT ... FROM ...`):
1. **FROM** `t1` — start with the source table.
2. **JOIN** `t2` ... **ON** `t1.column_a = t2.column_a` — combine tables.
3. **WHERE** `constraint_expression` — filter rows.
4. **GROUP BY** `column` — aggregate into groups.
5. **HAVING** `constraint_expression` — filter groups.
6. **SELECT** `column_a, column_b` — project columns.
7. **ORDER BY** `column ASC/DESC` — sort.
8. **LIMIT** `count` — cap the result set.

**Why it matters / when it applies.** Decision cues explained by this order: you **can't reference a `SELECT` alias in `WHERE`** because WHERE runs before SELECT (use it in ORDER BY, which runs after). **WHERE filters rows before grouping; HAVING filters after** — put non-aggregate filters in WHERE for efficiency, aggregate filters in HAVING. LIMIT applies last, after sorting. Understanding this order is how you reason about both correctness and performance (indexes help most at the FROM/JOIN/WHERE stages).

Diagram: https://assets.bytebytego.com/diagrams/0114-sql-query-logical-order.png

---

## 12. Learning SQL (component map)

**What it is.** SQL became a standard in 1986 and, over ~40 years, the dominant language for relational databases. Rather than reading the full ANSI SQL 2016 standard, learn it by its 5 functional components and focus on what your role needs.

**How it works.** The 5 components:
- **DDL** (Data Definition Language): `CREATE`, `ALTER`, `DROP` — define schema.
- **DQL** (Data Query Language): `SELECT` — query data.
- **DML** (Data Manipulation Language): `INSERT`, `UPDATE`, `DELETE` — modify data.
- **DCL** (Data Control Language): `GRANT`, `REVOKE` — permissions.
- **TCL** (Transaction Control Language): `COMMIT`, `ROLLBACK` — transactions.

**Why it matters / when it applies.** Decision cue by role: a **backend engineer** needs most of it (all five); a **data analyst** mainly needs a strong grasp of **DQL** (`SELECT`). Pick the components most relevant to your work rather than learning the whole standard breadth-first.

Diagram: https://assets.bytebytego.com/diagrams/0031-how-to-learn-sql.png

---

## Sources

12 source files (matches the guide list count):

1. what-is-osi-model.md
2. how-does-the-domain-name-system-dns-lookup-work.md
3. dns-record-types-you-should-know.md
4. explaining-8-popular-network-protocols-in-1-diagram.md
5. what-protocol-does-online-gaming-use-to-transmit-data.md
6. top-4-most-popular-use-cases-for-udp.md
7. ipv4-vs-ipv6.md
8. what-are-the-differences-between-paging-and-segmentation.md
9. what-is-a-deadlock.md
10. what-is-the-difference-between-process-and-thread.md
11. visualizing-a-sql-query.md
12. what-is-the-best-way-to-learn-sql.md

---

## TCP/IP Encapsulation (OSI data flow)  _(recovered from pre-migration README, Dec 2023 — dropped, no current guide)_

**What it is** — How application data is wrapped (encapsulated) with per-layer headers as it travels down the OSI/TCP-IP stack on send, and unwrapped (de-encapsulated) on receive.

**How it works** — Sending (Device A → Device B over HTTP):
1. Application layer adds an **HTTP header** to the data.
2. Transport layer adds a **TCP/UDP header** → TCP segment (source port, destination port, sequence number).
3. Network layer adds an **IP header** → IP datagram (source/destination IP addresses).
4. Data-link layer adds a **MAC header** → frame (source/destination MAC addresses).
5. Physical layer sends the frame over the wire as binary bits.
6–10. Device B reverses the process (de-encapsulation): headers are stripped layer by layer until the original data is readable.

**Why it matters** — Layering exists so each layer owns one responsibility and relies only on its own header for instructions, without needing to understand the data from the layer below. Complements the OSI-model concept.

Diagram (historical): `images/osi model.jpeg`
