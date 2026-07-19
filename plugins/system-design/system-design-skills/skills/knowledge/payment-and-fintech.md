# Payment & Fintech — Deep Dive

Developer-focused reference for building payment systems: card networks (VISA), bank rails (ACH, SWIFT), real-time systems (UPI), wallets (Apple/Google Pay), QR/scan-to-pay, money movement (clearing & settlement), reconciliation, idempotency, hotspot accounts, FX, plus the surrounding ecosystem, e-commerce, trading, and web3 context. Grounded entirely in the ByteByteGo system-design-101 source guides listed under Sources.

## Concept index (18 concepts, from 20 source files)

1. VISA card payment flow (authorization + capture/settlement)
2. Card network economics (how VISA makes money)
3. The payments ecosystem (players and roles)
4. ACH payment (US batch retail rail)
5. SWIFT (cross-border messaging)
6. UPI (India real-time payments)
7. Money movement: clearing & settlement layers
8. Payment system architecture (payment service / executor / wallet / ledger)
9. Reconciliation & double-entry bookkeeping
10. Avoiding double payment: retry + idempotency (exactly-once)
11. Hotspot accounts (scalability under contention)
12. Scan to pay (dynamic QR flow)
13. The 4 ways of QR code payment
14. Apple Pay vs Google Pay
15. Foreign exchange (FX) payments
16. Digital wallets: banks vs blockchain
17. How to learn payments (industry map)
18. Adjacent fintech: e-commerce workflow, stop-loss orders, web3

---

## 1. VISA card payment flow (authorization + capture/settlement)

**What it is**
The end-to-end flow when a cardholder swipes a credit card at a merchant. VISA, Mastercard, and American Express act as **card networks** (card schemes) that clear and settle funds between an **acquiring bank** (merchant's bank) and an **issuing bank** (cardholder's bank), which are usually different institutions. The network exists because pairwise bank-to-bank settlement would be quadratic and inefficient — the network is the single hub each bank talks to.

**How it works**
Two distinct flows. Actors: Cardholder, Merchant + POS terminal, Acquiring bank, Card network, Issuing bank.

Authorization flow (real-time, at swipe):
- Step 0: Issuing bank issues cards to customers.
- Step 1: Cardholder swipes card at the POS terminal to buy a product.
- Step 2: POS terminal sends the transaction to the acquiring bank (which provided the terminal).
- Steps 3–4: Acquirer forwards to the card network, which forwards to the issuing bank for approval.
- Steps 4.1–4.3: If approved, the issuing bank **freezes** the money; approval/rejection flows back to the acquirer and then to the POS terminal.

Capture & settlement flow (end-of-day, batch):
- Steps 1–2: Merchant hits "capture" on the POS at end of day; transactions are sent to the acquirer **in batches**, and the acquirer sends the batch file to the card network.
- Step 3: Card network performs **clearing** across acquirers and sends clearing files to the issuing banks. Clearing nets mutually offsetting transactions so the total count is reduced.
- Step 4: Issuing banks confirm correctness of clearing files and transfer money to the relevant acquiring banks.
- Step 5: Acquiring bank transfers money to the merchant's bank.

(Diagram confirms actors as Customer → Merchant/POS → Card Acquiring Bank → Card Network → Issuing Bank (Bank of America / Citi), with the two flows split into "Authorization Flow — customer receives approval in real time" and "Capture and Settlement Flow — merchant receives money at end-of-day".)

**Architecture guidance**
- Authorization ≠ settlement — money is frozen at auth but actually moves at end-of-day. Your ledger must model held/frozen funds separately from settled funds.
- Batch capture means merchant balance is eventually consistent; design payout timing around end-of-day settlement.
- Clearing is netting: settle net positions, not gross per-transaction, to cut settlement volume.
- Pitfall: treating auth success as "money received" — a captured transaction can still fail settlement/reconciliation.

Diagram: https://assets.bytebytego.com/diagrams/0403-visa-payment.jpg

## 2. Card network economics (how VISA makes money)

**What it is**
The fee structure of a card transaction that explains why credit cards are "the most profitable product in banks" and how VISA/Mastercard earn revenue.

**How it works**
Follows a $100 purchase:
- Step 1: Cardholder pays merchant $100.
- Step 2: Merchant pays the acquiring bank a **merchant discount fee** (compensation for the payment service, justified by higher sales volume from accepting cards).
- Steps 3–4: Acquiring bank keeps **$0.25 acquiring markup**; **$1.75 goes to the issuing bank as the interchange fee**. The merchant discount fee must cover the interchange fee. Interchange is set by the **card network** (not negotiated per merchant/bank, which would be inefficient).
- Step 5: Card network charges each bank **network assessments and fees** monthly. Example: VISA charges **0.11% assessment + $0.0195 usage fee per swipe**.
- Step 6: Cardholder pays the issuing bank for its services.

Why the issuer earns the largest slice (interchange): the issuer pays the merchant even if the cardholder defaults; pays the merchant before the cardholder pays the issuer (credit float); and bears operating costs — account management, statements, fraud detection, risk management, clearing & settlement.

**Architecture guidance**
- If you build for merchants, model the fee stack explicitly: merchant discount fee = interchange + acquiring markup + network assessment. Surface effective take-rate per transaction.
- Interchange is network-set and roughly fixed; your margin lever is the acquiring markup.
- Open question from source: whether big merchants get the same interchange as small ones (in practice they negotiate, but the source leaves it open).

Diagram: https://assets.bytebytego.com/diagrams/0041-how-does-visa-make-money.png

## 3. The payments ecosystem (players and roles)

**What it is**
A map of the distinct roles in card payments — useful for understanding where fintechs (PayPal, Stripe, Square) actually operate.

**How it works**
- Steps 0–1 (onboarding): Cardholder opens an account at the issuing bank and gets a debit/credit card. The merchant registers with an **ISO (Independent Sales Organization)** or **MSP (Member Service Provider)** for in-store sales; ISO/MSP partners with **payment processors** to open merchant accounts.
- Steps 2–5 (acquiring process): The **payment gateway** accepts the transaction and collects payment info → sends to a **payment processor**, which uses customer info to collect payment → the **acquiring processor** sends the transaction to the card network and owns/operates the merchant's account during settlement (not real-time).
- Steps 6–8 (issuing process): The **issuing processor** talks to the card network on the issuing bank's behalf, validating and operating the customer's account.

Fintechs usually start in one vertical (gateway, processor, acquirer, issuer-processor) and expand into others.

**Architecture guidance**
- Know which role you're building: gateway (accepts/collects), processor (moves data to network), acquirer (owns merchant account/settlement), issuer-processor (operates cardholder account). They have different regulatory and settlement responsibilities.
- The gateway is the thinnest, most API-friendly seam; acquiring/issuing carry balance-holding and settlement risk.

Diagram: https://assets.bytebytego.com/diagrams/0360-the-payments-ecosystem.png

## 4. ACH payment (US batch retail rail)

**What it is**
Automated Clearing House — the US retail payment system used for payroll direct deposit and similar retail transactions. It processes in **batches, not real-time**, and is a **next-day settlement** system.

**How it works**
Actors: Originator (e.g., employer), 3rd-party processor (e.g., Gusto), ODFI (Originating Depository Financial Institution), ACH operator, RDFI (Receiving Depository Financial Institution), Receiver.
- Step 0 (prerequisites): Originator opens an account at a commercial bank (the ODFI) — **only banks may initiate ACH directly**. The receiver authorizes the originator for certain transaction types.
- Step 1: Originator originates salary payment transactions, sent to a 3rd-party processor (Gusto) that handles ACH services (e.g., generating ACH files).
- Step 2: Processor generates ACH files and uploads them to an SFTP established by the ODFI, before the **7 PM cut-off (Day 1)**.
- Step 3: After business hours, ODFI forwards the ACH files to an **ACH operator** for clearing and settlement. Two operators exist: **FedACH** (Federal Reserve) and **EPN** (Electronic Payment Network, private).
- Step 4: Files are processed around **midnight** and made available to the RDFI.
- Step 5: RDFI credits the receiver's account per the file instructions (e.g., +$100) when it opens at **6 AM the next day (Day 2)**.

Since 2018, **Same Day ACH** allows same-business-day transfer. (Diagram timeline: upload by 7PM Day 1 → operator clears 7PM Day1–12:01AM Day2 → RDFI credits 6AM Day 2. Diagram also situates ACH in a "Payment Series" taxonomy: Large-Value Payment Systems = Fedwire, CHIPS, NSS, CLS; Retail Payment Systems = ACH, Check Clearing, Credit/Debit Card.)

**Architecture guidance**
- ACH is not real-time — build for next-day (or same-day) settlement latency; do not promise instant funds availability.
- Idempotency and file-level reconciliation matter: you submit batched files against a hard cut-off; a missed 7PM cut-off slips a full day.
- Distinguish LVPS (Fedwire/CHIPS — high-value, real-time gross) from retail rails (ACH — low-value, batched) when choosing a rail.

Diagram: https://assets.bytebytego.com/diagrams/0067-how-does-ach-payment-work.png

## 5. SWIFT (cross-border messaging)

**What it is**
The Society for Worldwide Interbank Financial Telecommunication — the main secure **messaging system** linking the world's banks for cross-border payments. Belgium-based, member-bank-run, handling millions of payment **messages** per day. Critically, SWIFT moves **messages, not money** — settlement happens elsewhere.

**How it works**
Actors: Bank A (New York), Regional Processor A, Slice Processor A, Slice Processor B, Regional Processor B, Bank B (London). Regional Processors handle input validation and output queuing; Slice Processors store and route messages safely.
- Step 1: Bank A sends a transfer-details message (destination Bank B) to Regional Processor A.
- Step 2: RP A validates format, sends to Slice Processor A.
- Step 3: SP A stores the message.
- Step 4: SP A tells RP A the message is stored.
- Step 5: RP A sends **ACK/NAK** to Bank A (ACK = will be sent to Bank B; NAK = will not).
- Step 6: SP A sends the message to Regional Processor B (London).
- Step 7: RP B stores the message temporarily.
- Step 8: RP B assigns a unique **MON (Message Output Number)** and sends to Slice Processor B.
- Step 9: SP B validates the MON.
- Step 10: SP B authorizes RP B to send the message to Bank B.
- Step 11: RP B sends the message to Bank B.
- Step 12: Bank B receives and stores the message.
- Step 13: Bank B sends **UAK/UNK** to RP B (UAK = received OK; UNK = checksum failure).
- Steps 14–15: RP B creates a report from Bank B's response, sends to SP B, which stores it.
- Steps 16–17: SP B sends a copy of the report to SP A, which stores it.

**Architecture guidance**
- SWIFT is a store-and-forward messaging network with per-hop acknowledgments (ACK/NAK at send, UAK/UNK at delivery) — model both the delivery ACK and the user-level ACK as separate states.
- Every hop persists the message (Slice Processors store; Regional Processors queue) — designed for auditability and non-repudiation, not speed.
- Fund settlement is separate from the message; reconcile the SWIFT message trail against the actual settlement rail.

Diagram: https://assets.bytebytego.com/diagrams/0348-swift-payment-messaging-system.png

## 6. UPI (India real-time payments)

**What it is**
Unified Payments Interface — an instant, real-time retail payment system by the **National Payments Corporation of India (NPCI)**. Accounts for ~60% of India's digital retail transactions. Formally: **payment markup language + a standard for interoperable payments**. A strong case study for national instant-payment design.

**How it works**
NPCI acts as a **switch** between acquiring banks and issuing banks, resolving account details from a VPA.

Registration:
- Bob provides phone number (+91...), does OTP verification, sets up a **VPA (Virtual Payment Address)** like `bobaxis`. The payment app creates the VPA with the acquiring bank, which returns it; app returns VPA to Bob.

Link to bank account:
- Bob links his SBI account with the VPA; request forwarded to NPCI. NPCI resolves account detail from VPA against issuing banks. Bob authenticates with account details and sets a PIN (used for 2FA) — routed all the way to the issuing bank.

Direct payment (Alice pays Bob INR 100):
- Step 1: Alice enters Bob's UPI ID and the amount in her payment app (PhonePe).
- Step 2: App verifies and forwards to NPCI via the acquiring bank (ICICI).
- Step 3: NPCI requests Axis Bank to resolve details for `bob@axis`.
- Step 4: NPCI deducts INR 100 from Alice's HDFC (issuing) account.
- Step 5: NPCI instructs SBI to add INR 100 to Bob's account.
- Step 6: On success, NPCI notifies the payment apps via acquiring banks.

(Diagram makes the layering explicit: Payment Apps [PhonePe/Google Pay] → Acquiring Banks [ICICI/Axis] → NPCI switch → Issuing Banks [HDFC/SBI]. Alice = `alice@ybl`, Bob = `bob@axis`.)

**Architecture guidance**
- VPA is an indirection layer over bank accounts — the switch (NPCI) resolves VPA → account, so accounts stay private and portable. Emulate this if you want interoperability without exposing account numbers.
- A central switch enables real-time interoperability across banks and apps; it becomes the availability-critical component (single hub).
- 2FA PIN is set at the issuing bank; authentication routes end-to-end, not held at the app.

Diagram: https://assets.bytebytego.com/diagrams/0400-upi-2.png

## 7. Money movement: clearing & settlement layers

**What it is**
The mechanics of how money actually moves when you buy something online, and the key insight that **information flow and fund flow are separated**. Two definitions:
- **Clearing**: calculating who should pay whom, and how much (netting).
- **Settlement**: real money moving between reserves in the settlement bank.

**How it works** (Bob buys a book from Claire's shop on Amazon via PayPal)

Pay-in flow (Bob → Amazon):
- Bob buys the book using PayPal. Amazon issues a money-transfer request to PayPal. Since Bob's debit-card payment token is stored in PayPal, PayPal transfers money on Bob's behalf to Amazon's bank account (Bank A).
- Both banks send transaction statements to the **clearing institution**, which nets transactions. (Example: if Bank A owes Bank B $100 and Bank B owes Bank A $500, the net position is Bank B pays Bank A $400.)
- Steps 1.5 & 1.6: Clearing institution sends clearing & settlement info to the **settlement bank**. Both banks hold pre-deposited **reserves** there, so actual money moves between two reserve accounts.

Pay-out flow (Amazon → seller Claire):
- Amazon tells Claire she'll be paid, issues a transfer request from its bank (Bank A) to the seller's bank (Bank C). Both banks record the transaction but **no real money moves yet**.
- Both banks send statements to the clearing institution.
- Steps 2.4 & 2.5: Clearing institution sends info to the settlement bank; money moves from Bank A's reserve to Bank C's reserve.

Three layers:
- **Transaction layer** — where purchases happen (information flow).
- **Payment & clearing layer** — payment instructions and netting (information flow).
- **Settlement layer** — actual money movement between reserves (fund flow).

(Diagram labels these three layers top-to-bottom and color-codes pay-in [blue, 1.x] vs pay-out [green, 2.x], with reserves in the settlement bank for Bank B / Bank A / Bank C.)

**Architecture guidance**
- Info flow ≠ fund flow. In the info flow money "appears" moved instantly; the real transfer happens at end-of-day between reserves. Your balances are provisional until settlement.
- Because the two flows are asynchronous, **reconciliation is mandatory** for data consistency (see §9).
- Model netting at the clearing layer to minimize settlement volume; hold reserves at the settlement bank.

Diagram: https://assets.bytebytego.com/diagrams/0127-buy-something-money-movement.jpg

## 8. Payment system architecture (payment service / executor / wallet / ledger)

**What it is**
The internal service decomposition of a payment system — what happens when you click "Buy".

**How it works**
- User clicks "Buy" → a **payment event** is generated and sent to the **payment service**.
- Payment service stores the payment event in the database.
- A single payment event may contain multiple **payment orders** (e.g., items from multiple sellers in one checkout). The payment service calls the **payment executor** for each order.
- Payment executor stores the payment order in the database.
- Payment executor calls an external **PSP** to finish the credit-card payment.
- On success, the payment service updates the **wallet** to record how much a given seller has; the **wallet service** stores the balance in the database.
- Then the payment service calls the **ledger** to update it; the **ledger service** appends new ledger info to the database.
- Every night the PSP/banks send **settlement files** (bank-account balance + all the day's transactions).

(Reconciliation diagram shows the same architecture with an "Inside / Outside" boundary: Payment Service → Payment Executor → external PSP [PayPal/Stripe/Adyen] → Card Schemes [VISA/Mastercard]; Payment Service also fans out to Ledger and Wallet, each with its own DB.)

**Architecture guidance**
- Separate event (the checkout) from order (per-seller/per-PSP execution) — one event → many orders. This enables partial success and per-order idempotency.
- Wallet (balances) and ledger (immutable double-entry record) are distinct services; the ledger is append-only.
- The PSP is the external boundary; everything inside must be reconciled against the nightly settlement file.

Diagram: https://assets.bytebytego.com/diagrams/0299-payment-system.jpeg

## 9. Reconciliation & double-entry bookkeeping

**What it is**
Comparing records across different systems to ensure amounts match — "the most painful process in a payment system" but a necessary safety net.

**How it works**
For a $200 PayPal purchase, three records must agree:
- eCommerce site: a $200 purchase order.
- PayPal: a $200 transaction record.
- Ledger: a **debit of $200 for the buyer** and a **credit of $200 for the seller** — **double-entry bookkeeping** (diagram shows the table: buyer debit $200, seller credit $200).

The internal ledger/wallet data is reconciled against the external PSP **settlement file** (diagram: settlement file crosses the Inside/Outside boundary into a Reconciliation component).

Pain points and solutions:
- **Data normalization**: records come in different formats (e.g., `2022/01/01` vs `Jan 1, 2022`). Solution: a transform layer to normalize formats.
- **Massive data volume**: use big-data processing. Near-real-time → a streaming platform like **Flink**; otherwise end-of-day **batch (Hadoop)**.
- **Cut-off time issue**: a record stamped 23:59:55 internally may be 00:00:30 (next day) in the external system, so it's missing from today's PSP records. Solution: classify as a **temporary break**, re-run against the next day's records; if matched, clear the break.

Even with exactly-once semantics, reconciliation is still needed — too many places can go wrong.

**Architecture guidance**
- Double-entry ledger (every transaction = balanced debit + credit) is the backbone; it makes discrepancies detectable.
- Build reconciliation as a first-class subsystem, not an afterthought — a safety net for the async info/fund flow gap.
- Handle cut-off/timezone boundary breaks explicitly with a "temporary break → retry next cycle" state rather than flagging false discrepancies.
- Choose streaming (Flink) vs batch (Hadoop) by whether you need near-real-time reconciliation.

Diagram: https://assets.bytebytego.com/diagrams/0298-payment-reconciliation.jpg

## 10. Avoiding double payment: retry + idempotency (exactly-once)

**What it is**
Preventing the most serious payment bug — **double-charging** a customer. The goal is **exactly-once** execution of a payment order.

**How it works**
Exactly-once = at-least-once AND at-most-once:
- **At-least-once via retry**: On network errors/timeouts, the client retries. (Diagram: client tries "Pay $10", fails on attempts 1–3 due to poor network, succeeds on the 4th.)
- **At-most-once via idempotency check**: Idempotency means the client can make the same call repeatedly and get the same result. The client generates a unique **idempotency key** (commonly a **UUID**, recommended by Stripe and PayPal) that expires after a period, and adds it to the HTTP header `<idempotency-key: key_value>`. (Diagram: first request `POST {idempotency-key: UUID}` → "Charge succeeded"; on retry with the same key the server has already seen the key and returns the previous message — does not process the request again.)

**Architecture guidance**
- Client generates the idempotency key (UUID) before the first attempt so retries carry the same key.
- Server persists (key → result); on a repeat key, return the stored result rather than re-executing — this is the core double-charge guard.
- Set a sensible key expiry; scope keys per payment order (§8).
- Retry (at-least-once) without idempotency (at-most-once) causes double charges; you need both halves for exactly-once.

Diagram: https://assets.bytebytego.com/diagrams/0178-double-charge.jpg

## 11. Hotspot accounts (scalability under contention)

**What it is**
A **hotspot payment account** is one with a large number of **concurrent operations** — e.g., a big merchant (Nike, P&G, Nintendo) running a promotion on Amazon Prime Day receives many concurrent purchase orders, making its balance row a database hotspot due to frequent updates.

**How it works**
Normal operation puts a **row lock** on the merchant's balance during updates, but this lock serializes writes → low throughput → system bottleneck. Three optimizations:
- **Rate limit**: cap requests per period; reject or retry the rest. Simple, improves responsiveness for some users, but degrades user experience.
- **Split the balance into sub-accounts**: one update locks only one sub-account; the others stay available. Increases write concurrency.
- **Cache to update balance first**: an in-memory cache absorbs the high-throughput balance updates; detailed statements/balances are written to the DB later, asynchronously.

**Architecture guidance**
- Row lock on a single balance is the default and the bottleneck; identify hotspot accounts before they melt under a promotion.
- Sub-account sharding trades a summation step (sum sub-accounts for true balance) for parallel writes — best when you need durable, accurate balances under load.
- Cache-first trades durability/consistency for throughput — pair it with async persistence and reconciliation.
- Rate-limiting is the cheapest but the bluntest; use as a backstop, not the primary strategy.

Diagram: https://assets.bytebytego.com/diagrams/0212-hotspot-accounts.png

## 12. Scan to pay (dynamic QR flow)

**What it is**
Paying from a digital wallet (PayPal, Paytm, Venmo) by scanning a merchant-presented QR code. Split into two sub-processes: merchant generates/displays the QR, then consumer scans and pays.

**How it works**
Actors: Cashier/checkout computer, PSP (with Payment Gateway service + DB), Consumer's digital wallet app.

QR generation (7 steps, completes in <1 second):
1. Cashier tallies goods (e.g., total $123.45, order ID SN129803) and clicks "checkout".
2. Cashier's computer sends the order ID and amount to the PSP.
3. PSP saves the info to its database and generates a **QR code URL**.
4. PSP's payment gateway reads the QR code URL.
5. Gateway returns the QR code URL to the merchant's computer.
6. Merchant's computer sends the QR code URL (or image) to the checkout counter.
7. Checkout counter displays the QR code.

Consumer payment:
1. Consumer opens the wallet app and scans the QR code.
2. After confirming the amount, taps "pay".
3. Wallet app notifies the PSP the consumer has paid the given QR code.
4. PSP payment gateway marks the QR as paid and returns success to the wallet app.
5. PSP payment gateway notifies the merchant that the consumer has paid.

(Diagram shows the QR encodes a PSP URL like `store:202207-SN129803` tying it to the order.)

**Architecture guidance**
- The QR encodes a URL/reference that ties to the order+amount server-side — the amount is authoritative at the PSP, not decoded from the QR by the client alone.
- This is merchant-presented + dynamic QR (one of the four modes in §13): the QR is generated per checkout and carries order context.
- Confirm-amount step before pay is a fraud/UX guard; the "paid" state transition happens at the PSP gateway which then notifies both parties.

Diagram: https://assets.bytebytego.com/diagrams/0323-scan-to-pay.png

## 13. The 4 ways of QR code payment

**What it is**
A 2×2 taxonomy of QR payment that holds across PayPal, Stripe, Paytm, WeChat, Alipay. Two independent questions produce four modes.

**How it works**
Question 1 — who presents the QR?
- **Consumer-presented mode**: you show the QR, the merchant scans it and does a **direct debit** of your account.
- **Merchant-presented mode**: the merchant shows the QR, you scan to pay and grant a **direct credit** from your account.

Question 2 — is the QR dynamic or static?
- **Dynamic QR**: generated on presentation (or regenerated every few seconds); can carry rich info — amount due, transaction type, etc.
- **Static QR**: generated once, used everywhere; usually only contains account info.

2×2 = four modes:
- Consumer-presented + static
- Consumer-presented + dynamic
- Merchant-presented + static
- Merchant-presented + dynamic

**Architecture guidance**
- Dynamic QR is safer and richer (amount bound to the code, short-lived) — prefer it for anything with a variable amount (see scan-to-pay §12, merchant-presented + dynamic).
- Static QR is cheapest to deploy (a printed sticker) but carries only account info; the payer enters the amount, so it's more prone to error/fraud.
- Consumer-presented (merchant scans → direct debit) vs merchant-presented (consumer scans → direct credit) changes who initiates the money-move authorization.

Diagram: https://assets.bytebytego.com/diagrams/0310-qr-code.jpg

## 14. Apple Pay vs Google Pay

**What it is**
Two secure mobile-payment implementations that differ mainly in **where the card data lives**. Both are secure; the architectures differ.

**How it works**
Two flows, registration (steps 1–3) and payment.

Registration:
- **Apple Pay**: Apple does **not** store card info — it passes the card info to the bank; the bank returns a token called **DAN (Device Account Number)** to the iPhone, which stores the DAN in a **special hardware chip** (secure element).
- **Google Pay**: card info is stored on the **Google server**; Google returns a **payment token** to the phone.

Payment (tap "Pay"):
- **Apple Pay**: the e-commerce server passes the **DAN** to the bank.
- **Google Pay**: the e-commerce server passes the **payment token** to the Google server; Google looks up the real card info and passes it to the bank.

In the diagram, a **red arrow** marks where credit-card info is on the public network (encrypted). Apple's model keeps real card data off Apple's servers (device-bound DAN); Google's model resolves the token server-side.

**Architecture guidance**
- Tokenization is the security core: never transmit/store the PAN — use a DAN (device-bound, hardware chip) or a server-resolved payment token.
- Apple's device-bound secure-element model minimizes central card-data exposure; Google's server-token model centralizes lookup (a bigger blast radius if the token server is breached, but easier cross-device).
- Watch which hops carry (even encrypted) card info over the public network and minimize them.

Diagram: https://assets.bytebytego.com/diagrams/0002-apple-pay.jpg

## 15. Foreign exchange (FX) payments

**What it is**
How a buyer paying in one currency results in a seller receiving another — Bob pays 100 USD, European seller Alice receives EUR.

**How it works**
Actors: Bob (Bank B), PayPal (accounts in Bank P1 USD, Bank P2 EUR), FX provider (Bank E), Alice (Bank A).
1. Bob sends 100 USD via a third-party payment provider (PayPal); money moves from Bob's account (Bank B) to PayPal's account in Bank P1.
2. PayPal must convert USD→EUR using an FX provider (Bank E); PayPal sends 100 USD to its USD account in Bank E.
3. 100 USD is sold to Bank E's **funding pool**.
4. Bank E's funding pool provides 88 EUR for the 100 USD, into PayPal's EUR account in Bank E.
5. PayPal's EUR account in Bank P2 receives 88 EUR.
6. 88 EUR is paid to Alice's EUR account in Bank A.

The forex market has 3 layers:
- **Retail market**: funding pools live here. PayPal pre-buys foreign currency for efficiency.
- **Wholesale market**: investment banks, commercial banks, FX providers; handles accumulated orders from retail.
- **Top-level participants**: multinational commercial banks holding large multi-country reserves.

When Bank E's funding pool needs more EUR, it goes up to the wholesale market to sell USD/buy EUR; when wholesale accumulates enough orders, it goes up to top-level participants (steps 3.1–3.3 and 4.1–4.3 in the diagram).

**Architecture guidance**
- Pre-funded funding pools at the retail layer let you settle FX instantly for the user while sourcing currency in bulk upstream — model the pool balance and its replenishment threshold.
- FX conversion is a distinct step with its own rate/spread (100 USD → 88 EUR); record both legs and the rate for reconciliation.
- The layered market means your effective rate/latency depends on how deep you have to go (retail pool → wholesale → top-level).

Diagram: https://assets.bytebytego.com/diagrams/0194-foreign-exchange.png

## 16. Digital wallets: banks vs blockchain

**What it is**
Contrast between wallet design in traditional banks vs on a blockchain (a distributed ledger) — and why VISA/PayPal invest in blockchains.

**How it works**
Traditional banking wallet:
- **Deposit**: Bob opens an account at BoA, deposits $100; account B1234 created, cash goes to the bank vault, wallet shows $100. To use Citibank he must repeat the whole onboarding.
- **Transfer**: Bob transfers $50 to Alice at Citi via BoA's app; deducted from B1234, credited to Alice's C512 — but **actual cash moves only at end-of-day settlement** between the banks.
- **Withdrawal**: Bob withdraws his remaining $50; deducted from B1234, gets cash.

Blockchain wallet:
- **Deposit/withdraw**: no cash — crypto only. Bob generates an **address** as recipient, stores the **private key** in a crypto wallet (e.g., MetaMask), then can receive crypto.
- **Transfer**: Bob enters Alice's address, sends 2 ETH, **signs the transaction with his private key** to authorize. Once confirmed on-chain, Bob's address has 8 ETH, Alice's has 101 ETH.

Differences: blockchain is a **distributed ledger** giving a unified interface — one account (an address) instead of many bank accounts; transfers confirm in **pseudo real-time** rather than waiting for end-of-day reconciliation; wallet services from different banks can merge into one global service.

**Architecture guidance**
- Bank model: per-institution accounts, custodial cash in a vault, deferred (end-of-day) settlement → needs reconciliation.
- Blockchain model: one address, self-custody via private key, near-real-time on-chain confirmation → settlement and record are the same event, reducing the info-flow/fund-flow gap (§7).
- Key management (private key = authority to move funds) is the critical security surface in the blockchain model — there's no "reset password".

Diagram: https://assets.bytebytego.com/diagrams/0087-blockchains.png

## 17. How to learn payments (industry map)

**What it is**
A top-down map of the payment industry — the components to understand before designing systems. (Frameworks differ by country.)

**How it works**
The industry is composed of:
- Regulatory Authority
- Central Bank
- Commercial Banks
- Non-Bank Payment Companies
- Payment Systems
- Clearing Networks
- Settlement Systems

Recommended source materials (from the guide): *Payment Systems in the U.S.* by Glenbrook, the BIS (Bank for International Settlements) website, and PayPal / Stripe / SWIFT documentation.

**Architecture guidance**
- Orient any design against these layers: who regulates, who holds reserves (central bank), who clears, who settles. The other concepts here map onto this skeleton (VISA = clearing network; ACH/UPI/SWIFT = payment systems; settlement bank = settlement system).
- This is a signpost/index guide (no flow) — use it as the mental table of contents.

Diagram: https://assets.bytebytego.com/diagrams/0254-learn-payment.png

## 18. Adjacent fintech context (e-commerce, stop-loss, web3)

Three supporting guides that surround payment systems.

**E-commerce workflow** — where payment sits in the larger commerce pipeline. Four business areas: **Procurement** (select suppliers/contracts, place orders, settle invoices), **Inventory** (goods delivered to storage, managed by inventory systems), **eComm platform** (product management, pricing, promotion; then user register/login → browse → cart → place order; order management **reserves stock** then user **pays**), **Transportation** (inventory sends outbound order to transportation for physical delivery; optional sign-for-delivery). Payment (steps 12–13) is one node: stock is reserved before payment. Design note in source: a big order may be **split** by warehouse/product type — decide where the "order splitting" system sits. Diagram: https://assets.bytebytego.com/diagrams/0179-e-commerce-works.png

**Stop-loss order** — a trading/risk primitive. Investor sets a stop-loss price to cap losses. Flow: investor submits a stop-loss order (e.g., 100 shares, sell at $36) → trading engine creates the order → engine **subscribes to real-time market data** and monitors price → when price falls to/below the trigger (e.g., $35) it converts to a **market order** and submits to the exchange → order is filled (matched to best buy orders), engine gets a **fill report** (e.g., sold at $35.5) → system notifies the investor. Note: a stop-loss triggers at the stop price but fills at the current market price, so actual fill can differ (slippage). Diagram: https://assets.bytebytego.com/diagrams/0345-stop-loss.jpg

**Web 3.0** — the ownership context behind blockchain wallets/payments. Web 1.0 (1991–2004) = **read only** (static catalog of pages). Web 2.0 (2004–now) = **read/write** (search, social, recommendation); apps persist user data and monetize it via ads — the main Web 2.0 business model. Web 3.0 = **read/write/own** — content stored on **IPFS** and **owned by users**; apps must get **authorization** and **pay** to access data. The ownership shift is why Web 3.0 is described as ad-free and why it underpins blockchain-native payments. Diagram: https://assets.bytebytego.com/diagrams/0416-what-is-web-3.png

---

## Sources (20 files)

1. how-does-visa-work-when-we-swipe-a-credit-card-at-a-merchant's-shop.md
2. how-does-visa-make-money.md
3. the-payments-ecosystem.md
4. how-does-ach-payment-work.md
5. swift-payment-messaging-system.md
6. unified-payments-interface-upi-in-india.md
7. money-movement.md
8. payment-system.md
9. reconciliation-in-payment.md
10. how-to-avoid-double-payment.md
11. handling-hotspot-accounts.md
12. how-does-scan-to-pay-work.md
13. 4-ways-of-qr-code-payment.md
14. how-applegoogle-pay-works.md
15. foreign-exchange-payments.md
16. digital-wallet-in-traditional-banks-vs-wallet-in-blockchain.md
17. how-to-learn-payments.md
18. e-commerce-workflow.md
19. what-is-a-stop-loss-order-and-how-does-it-work.md
20. what-is-web-3.md
