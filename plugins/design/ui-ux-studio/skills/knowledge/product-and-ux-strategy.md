# Product and UX Strategy

Planning reference for the `ui-ux-build` skill (stages 1–4) and the trust/psychology build stage. Covers intake, journey mapping, IA templates, conversion logic, microcopy patterns, trust signals, and ethical psychology. The `ui-ux-build` skill reads this doc before generating any output.

---

## Index

1. [Product understanding](#product-understanding)
2. [Intake questions](#intake-questions)
3. [UX strategy](#ux-strategy)
4. [Information architecture templates](#information-architecture-templates)
5. [Conversion & section purpose](#conversion--section-purpose)
6. [Content & microcopy](#content--microcopy)
7. [Trust building](#trust-building)
8. [Psychological triggers (ethical)](#psychological-triggers-ethical)
9. [Sources](#sources)

---

## Product understanding

The fields below define what the build skill must know before generating a page. Each field lists: what it captures, how to infer a recommended default from the user's prompt, and what to do when confidence is below 100%.

**Recommended defaults lower the cost of asking — they never replace asking. The build skill asks about any field it is not 100% confident about before proceeding.**

| Field | What it captures | Recommended default (infer from prompt) | Ask when… |
|---|---|---|---|
| **Product category** | SaaS / dev-tool / marketplace / fintech / consumer app / other | Read the product description literally. "API for X" → dev-tool; "buy and sell Y" → marketplace. | Category is ambiguous or spans more than one type. |
| **Primary persona** | The single user type the hero speaks to | Named in the prompt, or inferred from the problem ("teams", "founders", "shoppers"). | Multiple personas with different needs; unclear who the page is for. |
| **Primary goal** | What the user must do on this page (sign up, book demo, buy, install) | The first CTA the user mentions. | No CTA mentioned; goal could be lead gen or purchase or awareness. |
| **Secondary goal** | Next-best outcome if the primary goal is not met (e.g., email capture) | Implicit: if primary goal = demo booking, secondary ≈ newsletter or content download. | User does not mention one; assume none and ask. |
| **Tone** | Voice register: playful / professional / technical / editorial | Brand adjectives in prompt, competitor names, or product category (enterprise → professional by default). | Tone description is absent or contradictory. |
| **Trust level required** | Low (curiosity) / Medium (lead) / High (purchase / data access) | Correlates with primary goal: sign-up ≈ medium; payment / health / finance ≈ high. | Explicitly unclear or the product touches sensitive data/money. |
| **Market segment** | B2B enterprise / B2B SMB / prosumer / consumer | Inferred from persona and pricing signals. "Per seat" pricing → B2B. "Free to start" → SMB or consumer. | Segment is unstated and it changes IA significantly. |
| **Pricing model** | Free / freemium / subscription / one-time / usage-based / marketplace fee | Named in the prompt; if not named, note as unknown. Do not guess a pricing model. | Pricing is not stated — it changes conversion strategy fundamentally. |
| **Competitors** | 1–3 products the user positions against | Named explicitly, or inferred from category (e.g., fintech API → Stripe, Plaid). Do not infer silently; confirm inferred competitors with the user. | Competitors matter for differentiation copy; ask if unknown. |

### Confidence rule

Infer a recommended default only when the evidence in the prompt is unambiguous. If any field's default is "probably X but could be Y," treat confidence as below 100% and ask. Batch uncertain fields into the intake question set (see below) rather than asking one by one.

---

## Intake questions

When one or more product-understanding fields are below 100% confidence, ask the user a batched set of 3–5 questions before generating output. Never proceed with uncertain fields; an assumption baked into a build is harder to reverse than an upfront question.

### Question bank

Pick only the questions that match uncertain fields. Do not ask about fields you are already confident about.

**Q1 — Goal + persona (ask when primary goal or primary persona is unclear)**
> Who lands on this page, and what is the one thing you want them to do? (e.g., "sign up", "book a demo", "buy now", "install the CLI")

**Q2 — Tone (ask when tone cannot be inferred)**
> How should the product sound? Pick the closest: technical / professional / editorial / playful — or describe it in your own words.

**Q3 — Market segment + pricing (ask when segment or pricing is unclear)**
> Who buys this and how? (e.g., "self-serve, $29/month", "enterprise, annual contract", "free with paid add-ons", "marketplace commission")

**Q4 — Trust stakes (ask when product touches money, health, or sensitive data and trust level is unclear)**
> Does the user need to trust you with money, personal data, or sensitive decisions? What objections are you most worried about?

**Q5 — Competitors / differentiation (ask when positioning is unknown)**
> What are 1–3 products you are positioned against, and what is the single thing you do better?

### Intake rule

- Ask only fields you are not 100% confident about.
- If all fields are confident, skip intake entirely and proceed.
- Present each question with its recommended default pre-filled so the user can confirm or correct — this lowers response friction without replacing the ask.
- Do not generate any page output until intake is complete and all fields are at 100% confidence.

---

## UX strategy

### User journey template

Every landing page maps to this journey. Sections must answer each question in order; users who cannot answer a question at any step will drop.

```
Land         → What is this? (headline + subhead: category + primary benefit, 5 seconds)
What/why     → What does it do and why does it matter? (hero body / feature intro)
Trust me?    → Can I trust this product and company? (social proof, logos, metrics)
Solves me?   → Does it solve MY specific problem? (use-case scenarios, persona fit)
How?         → How does it work? (mechanism, flow, technical depth if needed)
Who else?    → Who else uses it and what happened? (testimonials, case studies)
How much?    → What does it cost? (pricing or clear next step)
Convert      → What do I do now? (CTA — sign up / book demo / install / buy)
```

Each stage requires a section or subsection. Missing a stage creates a drop; the user's next question goes unanswered and they leave.

### Objection mapping

Before writing copy, list the top objections the primary persona holds at each journey stage. Then ensure a section addresses each one.

Common objections by category:

| Persona type | Top objections |
|---|---|
| B2B buyer | "Will this work with our stack?" / "What happens to our data?" / "Who else our size uses this?" |
| Developer | "How long to integrate?" / "Does it cover my edge case?" / "Is this production-ready?" |
| Consumer | "Is this safe?" / "Can I get my money back?" / "Is this too complicated for me?" |
| Fintech user | "Is my money protected?" / "Are you regulated?" / "What are the real fees?" |
| Marketplace buyer | "Is the seller legit?" / "What if the product isn't as described?" / "How fast does it ship?" |

### Proof required per claim

Every claim in copy must be backed by the appropriate evidence type. Claims without proof are friction, not persuasion.

| Claim type | Required proof |
|---|---|
| Performance ("fastest", "most accurate") | Benchmark number + methodology note OR third-party test |
| Scale ("used by 10,000 teams") | Verifiable metric — logo wall, G2/Capterra review count, press coverage |
| Customer outcome ("saves 5 hours/week") | Named or attributed customer quote, or case study with before/after |
| Security / compliance ("SOC 2 certified") | Badge + link to public certificate or audit report |
| "Leading" / "best" / "top" | Third-party ranking OR delete — these are the first words users learn to ignore |

---

## Information architecture templates

Section order varies by product type, trust requirement, and persona. These are starting structures; reorder based on the primary persona's biggest concern.

### Dev-tool

```
1. Hero — what it does + install command or code snippet
2. Quick integration / "how it works in 3 lines"
3. Feature depth (tabs or cards): API, SDK, CLI, docs
4. Performance / reliability metrics
5. Language / framework support matrix
6. Testimonials from engineers / CTOs
7. Open source / community signals (GitHub stars, contributors)
8. Pricing (free tier prominent)
9. CTA — get started / install / read docs
```

### Enterprise SaaS

```
1. Hero — business outcome + enterprise-grade signals (security, compliance)
2. Logo wall (recognizable enterprise customers)
3. Problem / solution narrative (before / after)
4. Feature pillars (3–4 strategic capabilities, not feature lists)
5. Security & compliance section (SOC 2, GDPR, SSO, audit logs)
6. Customer case study (named, with metrics)
7. Integration ecosystem
8. Pricing or "contact sales" CTA
9. Second CTA + demo booking
```

### Consumer app

```
1. Hero — emotional benefit, not feature list; strong visual
2. Social proof (ratings, download count, press mentions)
3. How it works (3-step visual flow)
4. Key benefit 1 (with screenshot or demo)
5. Key benefit 2
6. Key benefit 3
7. Testimonials (relatable, peer-level)
8. Pricing / free tier
9. CTA — download / sign up / try free
```

### Fintech

```
1. Hero — safety + benefit (trust first, benefit second)
2. Regulatory / compliance signals (licenses, FDIC, FCA, etc.)
3. How it works (clear mechanism; avoid jargon)
4. Security section (encryption, 2FA, fraud protection)
5. Fees — total transparency; hidden fees are conversion killers
6. Customer reviews (ratings platforms, star count)
7. Press coverage / third-party validation
8. FAQ (address the real fear questions)
9. CTA — open account / get started
```

### Marketplace

```
1. Hero — for both supply and demand sides if two-sided; primary side first
2. Trust signals for the transaction (buyer protection, seller vetting)
3. Browse entry point (search, categories, featured listings)
4. How the marketplace works (buyer and seller flow)
5. Supply quality signals (verified sellers, review count)
6. Demand signals (number of buyers, order volume)
7. Fees / commission transparency
8. Testimonials from both sides
9. CTA — list your product / start shopping
```

**Reorder rule:** anchor the first section on the persona's single biggest concern. If the persona fears scams (marketplace), trust comes before features. If the persona fears complexity (dev-tool), integration speed comes before testimonials.

---

## Conversion & section purpose

Every section on a page has one job. Sections that do not serve a conversion purpose or answer a journey question earn deletion.

| Section | Primary job | Conversion signal |
|---|---|---|
| **Hero** | Communicate the category and primary benefit in ≤5 seconds | Headline + subhead + primary CTA above the fold |
| **Social proof bar** | Eliminate the "is this real?" question immediately | Logos of known brands; 3 is minimum for credibility, 6–8 is optimal |
| **Problem / pain** | Create identification — "this is for me" | Specific language drawn from customer interviews, not generic pain |
| **Solution / how it works** | Make the mechanism believable | Step-by-step or before/after; avoid vague capability claims |
| **Features** | Answer "does it do what I need?" | Specific capabilities with use-case framing; not a laundry list |
| **Testimonials** | Peer validation — "someone like me did this" | Named, attributed, with outcome if possible; anonymous quotes are weak |
| **Case study** | Outcome proof — "this is what happened" | Metrics + named company; buyer objection → result format |
| **Pricing** | Remove the "what will this cost me?" question | Clear tiers; highlight recommended; no hidden fees |
| **FAQ** | Handle remaining objections without a sales call | Address the real fear questions the persona holds |
| **CTA (final)** | Catch the user who scrolled the whole page | Repeat the primary CTA + reinforce the main benefit in 1 line |

### CTA-first ordering rule

Place the primary CTA in the hero. Do not make the user scroll to find it. Every section below the fold is persuasion infrastructure leading back to the same CTA. The final CTA section repeats it for users who needed more convincing.

---

## Content & microcopy

### Headlines

- Lead with the outcome or benefit, not the feature or category.
- Max 8–10 words for a hero headline; every additional word costs attention.
- Test: does the headline work if you delete the product name? If yes, it is specific enough to stand alone; if not, it is probably too category-generic.
- Avoid: "The [adjective] way to [category verb]" as a template — it is the most overused SaaS headline pattern.

### Subheads

- The subhead's job is to add one new piece of information the headline does not contain.
- If the subhead just restates the headline in more words, delete it.
- Ideal: 1–2 sentences, one claim, one proof signal or mechanism hint.

### CTA copy

- Verb + outcome: "Start for free", "Book a demo", "Install in 30 seconds", "Get your report".
- Avoid: "Submit", "Click here", "Learn more" as primary CTAs. These are non-committal and carry no benefit.
- Secondary CTA (if present) must be visually subordinate and offer a lower-commitment action than the primary.

### Microcopy

- Helper text under form fields: confirm what happens, not what the field is. "We'll only use this to send your receipt" > "Email address".
- Button confirmation states: "Creating your account…" → "Account created — check your email" — give feedback at every step.
- Error messages: cause + remedy in plain language. "That email is already registered — sign in instead" > "Error 409".
- Privacy note under email fields: one line, specific. "No spam. Unsubscribe anytime." beats legal boilerplate at the field level.

### Empty states

- Never a blank area. Minimum: icon + heading + one-line description.
- Preferred: icon + heading + description + optional first-action CTA.
- Example: "No projects yet — create your first one to get started" + "New project" button.

### No lorem ipsum

Lorem ipsum is never acceptable in build output, even as a placeholder. All copy must be real or clearly marked `[PLACEHOLDER: describe what goes here]`.

---

## Trust building

Trust signals are not decorative. Match the signal type to the trust level required and the persona's primary fear.

### Logo walls

- Use when: B2B or enterprise persona; recognition of known brands eliminates the "is this legitimate?" question faster than any copy.
- Minimum 3 logos for any effect; 6–8 is the sweet spot for credibility without clutter.
- Show brands the target persona recognizes — a logo the persona has never heard of provides no trust value.
- Avoid: logos of companies that no longer exist or that publicly had problems with the product.

### Metrics and social proof numbers

- Use when: scale matters to the persona (marketplaces, platforms, networks where volume = value).
- Must be accurate and verifiable. Round numbers that are obviously inflated ("10,000+ users" when you have 10,200) undermine trust.
- Format: "12,000 teams", "4.8 / 5 across 2,400 reviews", "99.97% uptime last 12 months".

### Testimonials

- One clear outcome per testimonial; unfocused praise is weak.
- Attribution minimum: first name + last name + company + role. Anonymous = low trust.
- Photo adds trust on consumer products; name + company is sufficient on B2B.
- 3 testimonials > 1 long testimonial. Variety of roles/industries increases coverage.

### Case studies

- Use when: high-trust-level purchases (enterprise, fintech, data-sensitive products).
- Structure: problem → solution → measurable result. Named company preferred; "a Fortune 500 retailer" is last resort.
- Metrics make case studies credible; outcomes without numbers read as marketing copy.

### Security and compliance signals

- Use when: product handles payments, health data, personal data, or business-critical processes.
- Surface: SOC 2 Type II, ISO 27001, GDPR / CCPA compliance, HIPAA, FCA/SEC registration, PCI DSS.
- Link directly to the certificate or audit summary — "we're SOC 2 certified" without a link is weaker than the link alone.
- Placement: near the CTA if the fear is high; in a dedicated security section if it is a major objection.

### Certifications and awards

- Use when: the target persona trusts them (e.g., G2 badges for SMB SaaS, Gartner for enterprise).
- Avoid: self-awarded badges, "as featured in" with low-authority publications, or certifications the persona has never heard of.

### Trust by persona and trust level

| Trust level | Required minimum signals |
|---|---|
| Low (curiosity / free signup) | Company name and product clarity; optionally a logo or two |
| Medium (lead gen / trial) | Logo wall or review count; one or two testimonials |
| High (purchase / data access) | Logo wall + testimonials + one case study + security/compliance signals |
| Very high (enterprise / regulated) | Named case studies + security section + compliance certifications + contact-us path |

---

## Psychological triggers (ethical)

These triggers are grounded in established persuasion research and used to reduce friction for decisions the user would make anyway with full information. **No dark patterns. No fake scarcity. No manipulation.** Any trigger that requires deception, artificial urgency, or manufactured social proof is prohibited.

### Curiosity

**What:** Incomplete information creates a desire to resolve the gap.
**Ethical use:** Headlines that name a problem without giving the full answer ("Why most API integrations fail in production — and how to avoid it"). Teaser sections that show part of a result.
**Prohibited:** Clickbait that withholds information to generate a click but delivers no resolution.

### Social proof

**What:** People look to others for guidance on decisions, especially under uncertainty.
**Ethical use:** Real customer counts, review ratings from verified platforms (G2, Trustpilot, App Store), genuine testimonials with attribution.
**Prohibited:** Fake review counts, purchased testimonials, implied social proof ("thousands of happy customers" with no verification path).

### Authority

**What:** Signals of expertise or legitimacy reduce perceived risk.
**Ethical use:** Real certifications, press coverage in recognizable publications, named advisors or investors, engineer credentials for technical products.
**Prohibited:** Implied authority that does not exist ("as featured in" a publication that ran a paid placement as editorial; fake awards).

### Scarcity and urgency

**What:** Limited availability increases perceived value and reduces delay.
**Ethical use:** Real deadlines (beta access closes Friday; early-bird pricing ends at launch), real seat limits (cohort-based programs with fixed enrollment).
**Prohibited:** Fake countdown timers that reset, fabricated "only 3 left" messages for digital products, artificial urgency that pressures users to decide before they have enough information.

### Reciprocity

**What:** Receiving something of value creates a felt obligation to give in return.
**Ethical use:** Genuinely useful free tools, templates, reports, or content that stands alone — not a bait-and-switch where the "free" resource is hollow.
**Prohibited:** Faking the value of a free resource to extract personal data; withholding the promised value after the conversion.

### Commitment and consistency

**What:** People follow through on positions they have already taken.
**Ethical use:** Small "yes" micro-steps that genuinely lead to the outcome the user wants (e.g., a checklist, a starter template, a free tier that demonstrates real value).
**Prohibited:** Using the principle to trap users in escalating commitments they did not understand upfront (the "foot-in-the-door to lock-in" pattern).

### Familiarity

**What:** Exposure increases preference; the recognizable feels safer.
**Ethical use:** Design conventions that match the user's existing mental models; platform-native patterns for the context (iOS-native for an iOS app; shell conventions for a CLI tool).
**Prohibited:** Mimicking trusted brand visual identities to create false association.

### Guardrail checklist

Before shipping any trust or persuasion section, confirm:

- [ ] Every social proof number is accurate and has a verification path.
- [ ] No fake countdown timers or fabricated scarcity for non-scarce resources.
- [ ] No dark patterns: no trick questions, confirm-shaming, hidden unsubscribes, or roach motels.
- [ ] Every "free" offer delivers what it promises before asking for anything in return.
- [ ] Urgency is real (tied to an actual event or constraint) or not used at all.
- [ ] No psychological trigger is used to push a user toward a decision they would reverse if fully informed.

---

## Sources

- **VoltAgent/awesome-design-md** (MIT) — curated design principles and heuristics that informed the trust signal taxonomy and persuasion trigger list.
- **Original strategy content** — product understanding fields, intake question bank, journey template, IA templates by product type, conversion section taxonomy, microcopy patterns, and ethical guardrails are original content written for this knowledge base, drawing on established product-design and conversion-rate-optimization practice (Fogg Behavior Model, Cialdini's influence principles, Nielsen Norman Group conversion research, and landing page practice from Copyhackers and ConversionXL).
