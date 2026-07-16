# Technical Interviews

Deep-dive knowledge for developers prepping technical interviews: SQL join mechanics, the full request lifecycle when you type a URL/google.com into a browser, a 7-step system design interview framework, and a curated study-material map. Grounded entirely in ByteByteGo system-design-101 source guides.

## Concept index (5 concepts)

1. SQL Joins — the 4 core types and their exact mechanics
2. What happens when you type google.com into a browser (detailed lifecycle)
3. What happens when you type a URL into your browser (URL anatomy + request flow)
4. How to ace system design interviews (7-step framework)
5. Recommended materials for cracking technical interviews (study map)

---

## 1. SQL Joins — the 4 core types

**What it is**
A join combines rows from two tables based on a matching column. The source covers the top 4 types: INNER, LEFT, RIGHT, and FULL OUTER. The canonical example joins a `USER_TABLE` (User ID, User Name) to an `ORDER_TABLE` (User ID, Order ID) on `USER_ID`.

**How it works / step-by-step**

Sample data (from the diagram):
- USER_TABLE: `123 Bob`, `124 Alice`, `125 Carrie`
- ORDER_TABLE: `123 333`, `123 222`, `126 111` (INNER example) / `126 666` (LEFT/RIGHT/FULL examples)

- **INNER JOIN** — returns only rows that match in *both* tables.
  ```sql
  SELECT *
  FROM USER_TABLE a
  INNER JOIN ORDER_TABLE b
  ON a.USER_ID = b.USER_ID
  ```
  Result: `123 Bob 333`, `123 Bob 222`. (Carrie and order 126 drop out — no match.)

- **LEFT JOIN** — returns *all* records from the left table plus matching records from the right. Non-matches on the right come back as NULL.
  ```sql
  SELECT *
  FROM USER_TABLE a
  LEFT JOIN ORDER_TABLE b
  ON a.USER_ID = b.USER_ID
  ```
  Result: `123 Bob 333`, `124 Alice 111`, `125 Carrie NULL`. (Carrie kept, order ID NULL.)

- **RIGHT JOIN** — mirror image: *all* records from the right table plus matching records from the left. Unmatched left side is NULL.
  ```sql
  SELECT *
  FROM USER_TABLE a
  RIGHT JOIN ORDER_TABLE b
  ON a.USER_ID = b.USER_ID
  ```
  Result: `123 Bob 333`, `124 Alice 111`, `126 NULL 666`. (Order 126 kept, user name NULL.)

- **FULL OUTER JOIN** — returns all records where there is a match in *either* table (union of LEFT and RIGHT). Both sides can be NULL.
  ```sql
  SELECT *
  FROM USER_TABLE a
  FULL OUTER JOIN ORDER_TABLE b
  ON a.USER_ID = b.USER_ID
  ```
  Result: `123 Bob 333`, `124 Alice 111`, `125 Carrie NULL`, `126 NULL 666`.

**Interview guidance / how to apply**
- Reason about which side is preserved: LEFT keeps the left table whole, RIGHT keeps the right. The unmatched side becomes NULL — a common gotcha in output-prediction questions.
- INNER = intersection; FULL OUTER = union. LEFT/RIGHT keep one full set plus the intersection.
- Watch the sample data: INNER produces *two* Bob rows because Bob has two orders (one-to-many). Joins multiply, they don't just line up.
- Memorize the `ON a.USER_ID = b.USER_ID` skeleton; the join *type* is the only word that changes.

Diagram: https://assets.bytebytego.com/diagrams/0367-top-4-types-of-sql-joins.png

---

## 2. What happens when you type google.com into a browser (detailed lifecycle)

**What it is**
The end-to-end journey of a page request, from keystroke to rendered page, using google.com and HTTP/1.1 as the example. This is the more detailed of the two URL-lifecycle guides — it names the DNS server hierarchy, the TCP handshake messages, and the browser rendering pipeline.

**How it works / step-by-step**

1. You type the website address into the browser's address bar.
2. The browser checks its **cache** first. On a cache miss, it must find the IP address. (Diagram shows the cache layers as Browser → Operating System → Router → ISP.)
3. **DNS lookup** begins (like looking up a phone number). The request walks the DNS server chain: **Root Name Server → TLD Nameserver → Authoritative Nameserver**, and the IP address is finally retrieved.
4. The browser **initiates a TCP connection** (a handshake). For HTTP/1.1, client and server perform a **TCP three-way handshake**: **SYN → SYN-ACK → ACK**, ending in "Handshake Success."
5. Once the handshake succeeds, the browser makes an **HTTP request** (`GET www.google.com`) and the server responds with **HTML, CSS, and JS files** (the "Server Response").
6. The browser **processes** the response: it parses the HTML document and builds the **DOM tree**, and parses the CSS stylesheet to build the **CSSOM tree** (each via a Tokenizer).
7. The browser **executes the JavaScript** and renders the page through stages: **Tokenizer → Parser → Render Tree → Layout → Painting**. (The JS engine is loaded/executed as part of this — "Load JavaScript.")
8. Finally, the webpage appears on your screen.

The diagram also labels the browser's internal engines: **Browser Engine, Rendering Engine, Networking, JS Engine.**

**Interview guidance / how to apply**
- This is a classic warm-up/systems question. Hit the four phases in order: **address resolution (cache → DNS), connection (TCP handshake), transfer (HTTP request/response), rendering (parse → paint).**
- Name specifics interviewers listen for: the SYN/SYN-ACK/ACK handshake, the recursive DNS chain (root/TLD/authoritative), and DOM + CSSOM → render tree → layout → paint.
- Mention the multi-layer cache (browser/OS/router/ISP) to show you understand why repeat lookups are fast.

Diagram: https://assets.bytebytego.com/diagrams/0410-what-happens-when-you-type-google-in-your-browser.png

---

## 3. What happens when you type a URL into your browser (URL anatomy + request flow)

**What it is**
A companion lifecycle guide that starts by dissecting URL structure, then walks the request. Uses `http://example.com/product/electric/phone` and a user named Bob.

**How it works / step-by-step**

URL anatomy — the example URL has 4 parts:
- **scheme** — `http://`. Tells the browser to connect to the server using HTTP.
- **domain** — `example.com`. The domain name of the site.
- **path** — `product/electric`. The path on the server to the requested resource.
- **resource** — `phone`. The name of the resource Bob wants.

Request flow:
1. Bob enters the URL and hits Enter.
2. The browser looks up the IP for the domain via a **DNS lookup**. Data is cached at multiple layers: **browser cache, OS cache, local network cache, and ISP cache.**
   - 2.1. If the IP isn't in any cache, the browser goes to **DNS servers** to do a **recursive DNS lookup** (via a DNS Resolver) until the IP is found.
3. With the IP in hand, the browser **establishes a TCP connection** with the server.
4. The browser **sends an HTTP request**. Example:
   ```
   GET /phone HTTP/1.1
   Host: example.com
   ```
5. The server processes the request and **sends back a response**. For success the status code is `200`. Example:
   ```
   HTTP/1.1 200 OK
   Date: Sun, 30 Jan 2022 00:01:01 GMT
   Server: Apache
   Content-Type: text/html; charset=utf-8

   <!DOCTYPE html>
   <html lang="en">
   Hello world
   </html>
   ```
6. The browser **renders the HTML content.**

**Interview guidance / how to apply**
- When asked this, lead with URL structure (scheme/domain/path/resource) — it shows precision before you dive into the network flow.
- Be able to write a raw HTTP request/response by hand: the request line (`GET /phone HTTP/1.1` + `Host:` header) and a `200 OK` response with its headers. Interviewers probe whether you actually know the wire format.
- Same backbone as concept 2 (cache → recursive DNS → TCP → HTTP → render); this version is lighter on rendering internals but heavier on URL parsing and the literal HTTP messages.

Diagram: https://assets.bytebytego.com/diagrams/0393-type-a-url-into-your-browser.png

---

## 4. How to ace system design interviews (7-step framework)

**What it is**
A repeatable 7-step process for the system design round. The framework moves from requirements down to reliability.

**How it works / step-by-step**

1. **Requirements Clarification** — Clarify functional *and* non-functional requirements. Ask questions to understand core features plus non-functional aspects: data volume, availability, scale, etc. (Diagram splits these: Functional = core features, user profiles, user channels, data types, integrations; Non-functional = data volume, scale needed, consistency needs, latency, availability.)
2. **Capacity Estimation** — Estimate capacity across: number of users, traffic, storage/memory needs, and compute + networking requirements.
3. **Create High-Level Design** — Break the system into components (client apps, servers, load balancers, databases, etc.). Draw a simple block diagram showing components and their interactions; focus on **data flow**. (Diagram lists HLD inclusions: client applications, load balancers and CDNs, application services, message queues, external systems — plus a Cache tier.)
4. **Database Design** — Model the data and choose the right database type, then design the schema. (Diagram contrasts Relational: SQL, MySQL, SQL Server vs Non-relational: Key-Value, Document, Graph.)
5. **Interface Design** — Define interfaces: API endpoints or event models exchanged between components. Choose a communication approach: **REST, GraphQL, gRPC, or event-driven.** (Diagram shows HTTP verbs GET/POST/PUT/DELETE and a Producer → Consumer messaging pattern.)
6. **Scalability and Performance** — Address scalability, performance, and latency. Techniques: vertical and horizontal scaling, caching, indexing, denormalizing, sharding, replication, CDNs, etc.
7. **Reliability and Resiliency** — Identify single points of failure and mitigate their impact. (Diagram shows a gateway service and single-points-of-failure nodes being replicated/routed around.)

The diagram closes with Fred Brooks: *"The hardest single part of building a software system is deciding precisely what to build"* — reinforcing step 1.

**Interview guidance / how to apply**
- Run the steps *in order*. Starting requirements-first (not jumping to architecture) is exactly what interviewers score. The Brooks quote is the thesis: nail *what* to build before *how*.
- Time-box: spend real time on steps 1–2 (requirements + capacity) — under-clarifying is the most common failure mode.
- In step 3 keep the first diagram simple and data-flow-centric; add caches/queues/CDNs as you refine.
- Justify your database choice (step 4): relational vs the non-relational family (key-value/document/graph) based on the access patterns from steps 1–2.
- For step 5, pick a protocol deliberately (REST/GraphQL/gRPC/event-driven) and know the CRUD verbs.
- Always finish with scalability (step 6) and reliability (step 7) — name concrete techniques (sharding, replication, CDNs) and call out SPOFs.

Diagram: https://assets.bytebytego.com/diagrams/0104-how-to-ace-system-design-interviews-like-a-boss.png

---

## 5. Recommended materials for cracking technical interviews (study map)

**What it is**
A curated map of study resources grouped by interview type. Use it to build a prep plan.

**How it works / step-by-step** (resources by category)

- **Coding** — Leetcode; *Cracking the Coding Interview* (book); Neetcode.
- **System Design Interview** — *System Design Interview* Books 1 & 2 by Alex Xu, Sahn Lam; Grokking the System Design (Design Guru); *Designing Data-Intensive Applications* (book).
- **Behavioral interview** — Tech Interview Handbook (GitHub repo); A Life Engineered (YouTube); the STAR method (general framework).
- **OOD (Object-Oriented Design) Interview** — Interviewready; OOD by Educative; *Head First Design Patterns* (book).
- **Mock interviews** — Interviewing.io; Pramp; Meetapro.
- **Apply for Jobs** — LinkedIn; Monster; Indeed.

**Interview guidance / how to apply**
- Map each interview *round* to its resource bucket: coding round → Leetcode/Neetcode/CtCI; system design → Alex Xu books + DDIA; OOD → Head First Design Patterns; behavioral → STAR + Tech Interview Handbook.
- Use STAR (Situation, Task, Action, Result) to structure behavioral answers.
- Practice under realistic conditions via mock-interview platforms (Interviewing.io, Pramp, Meetapro) before the real thing.

Diagram: https://assets.bytebytego.com/diagrams/0353-my-recommended-materials-for-cracking-your-next-technical-interview.png

---

## Sources (5 files)

1. how-do-sql-joins-work.md
2. how-to-ace-system-design-interviews-like-a-boss.md
3. my-recommended-materials-for-cracking-your-next-technical-interview.md
4. what-happens-when-you-type-a-url-into-your-browser.md
5. what-happens-when-you-type-google.md
