# toolkit-methods

Method procedures for the four designer-toolkit deliverables.

---

## Design rationale

A design rationale justifies a decision so others can evaluate it, revisit it, or override it with better evidence — not just reverse-engineer "what you built."

### Structure: problem → option → tradeoff → choice

**1. Problem statement**
State the specific problem the decision solves. One sentence. No solution language.
> "Users abandon the checkout flow at the payment step when their card is declined."

**2. Options considered**
List ≥ 2 realistic alternatives. For each: name it, describe it in one line, note why it was plausible.
Do not mention the chosen option yet — let the tradeoff analysis do the work.

**3. Tradeoffs**
For each option, name what it wins on and what it costs. Use a table if ≥ 3 options:

| Option | Wins on | Costs |
|--------|---------|-------|
| Inline error with retry | Immediate feedback; no modal interrupt | Requires card field re-entry |
| Modal with support link | Escalation path always visible | Adds a step; can feel alarming |

**4. Choice + rationale**
Name the chosen option. In 1–3 sentences: which tradeoff tipped the decision, and why that tradeoff matters for this context (user type, business constraint, evidence).
> "Chose inline error with retry because card re-entry is fast and keeping the user on-page reduces drop-off more than the support path recovers. Modal reserved for hard declines only."

**5. Decision log (optional)**
Date, author, decision trigger (design review / user testing / eng constraint).

### Rules
- One rationale per decision. Don't bundle.
- Cite evidence if available (usability test, metric, engineering constraint). Flag gaps as `[ASSUMPTION: ...]`.
- Never write rationale after the fact as a justification — write it as a decision record.

---

## Presentations/decks

A design-review deck must move the audience from "here is what we made" to "here is the decision we need from you."

### Design-review deck structure

**Slide 1 — Context (1 slide)**
Problem statement + user + business goal. No solutions yet.
One sentence each. Audience should agree on the problem before seeing the design.

**Slide 2 — Constraints (1 slide)**
What shaped the solution: timeline, technical limits, research findings, prior decisions.
Keep short. This is why the solution looks the way it does.

**Slide 3 — Options considered (1–2 slides)**
The alternatives you rejected and why. Show enough to prove the chosen direction earned its place.
A 2-column format (option / why not chosen) works well.

**Slide 4 — The design (2–4 slides)**
Annotated screens or flows — no walls of text. Each annotation calls out one decision.
Lead with the user's journey, not the component inventory.

**Slide 5 — Evidence (1 slide)**
What you validated: usability test findings, metric baselines, or `[ASSUMPTION: ...]` labels where you have not yet tested.
No ungrounded claims presented as facts.

**Slide 6 — Ask (1 slide)**
A single, specific ask from the audience: approval, a specific decision, or a named risk to accept.
One ask. Audiences that leave without a decision were never given one.

### Rules
- Narrative arc: problem → constraints → options → design → evidence → ask.
- Annotate decisions, not features. "Why this" beats "what this is."
- Kill any slide that doesn't move the audience toward the ask.
- Practice the "so what?" test: every slide should answer it.

---

## Case studies

A design case study is a STAR-style narrative that proves craft and judgment — not a portfolio of screenshots.

### STAR structure: context → role → process → outcome

**Context**
- What was the product/feature? What problem existed?
- Who were the users? What was the business situation?
- What constraints applied (timeline, team size, legacy system)?
- One paragraph. Make the stakes clear.

**Role**
- What specifically did you own? (Not "I was on the team" — name your deliverables.)
- Who else was involved and how did you collaborate?
- If solo: say so.

**Process**
The body of the case study. Walk through what you actually did, in order:

1. Discovery — how you defined the problem (research method, what you learned)
2. Framing — how you narrowed from problem space to design direction
3. Iteration — key decision points, what changed and why (design rationale format applies here)
4. Validation — how you tested (method, sample, findings)
5. Handoff — how you worked with engineering, what specs you produced

Each step: one paragraph or a tight bullet list. Include what failed and what you learned.

**Outcome**
- Measurable result (metric, time frame, baseline). Use `[ASSUMPTION: ...]` if you can't verify a number.
- What shipped vs. what was scoped out (and why).
- What you would do differently.

### Rules
- Specificity beats polish. One real decision with real tradeoffs > five polished screens with no context.
- Name your constraints. "We had 3 weeks" is information. "It was fast-paced" is noise.
- Show failure. A case study with no wrong turns reads as fabricated.
- Keep to ≤ 800 words for a written case study; ≤ 6 slides for a deck version.

---

## UX writing

Microcopy rules for verbs, clarity, error messages, and empty states.

### Verbs and labels

**Use verbs for actions, nouns for objects.**
- Button: "Save changes" not "Save" (adds specificity) or "Submission" (noun, not action).
- Link: "View all invoices" not "Click here."
- Heading: noun phrase or question — "Your payment methods" or "What happened to my order?"

**Match the user's mental model, not the system's.**
- The user "sends a message" — the system "creates a message record." Write "Send" not "Submit."
- "Remove" (reversible) vs. "Delete" (permanent). Mean what you say.

**Avoid -ing forms on buttons.** "Saving…" is a loading state, not a label. "Save" is a label.

### Clarity rules

**One idea per sentence.** If you used a semicolon in UI copy, split it.

**Front-load the important word.** Users scan left-to-right. "Password must be 8+ characters" not "Your password needs to have at least 8 characters."

**Don't explain the UI — describe the outcome.**
- Weak: "Click the button below to confirm your email address."
- Strong: "Confirm your email to start using your account."

**Avoid hedging.** "Please note that…" / "It is important to…" — delete it, say the thing.

**Plain words over jargon.** "We couldn't verify your identity" not "Identity verification failed."

### Error messages

Error messages must answer two questions: **what happened** and **what to do next**.
A message that answers only one is incomplete.

**Formula:** [What happened] + [Why, if it helps] + [What to do next].

**Rules:**
1. **Non-blaming.** Never imply the user caused the error unless they literally did and knowing it helps them fix it.
   - Wrong: "You entered an invalid card number."
   - Right: "We couldn't process that card number. Check the number and try again."
2. **Actionable.** Every error ends with a clear next step. If there is no user action available, say who to contact and how.
3. **Specific.** "Something went wrong" is a dead end. Name what went wrong at the level of specificity you can confirm.
4. **No apology stacking.** "We're sorry, but unfortunately we were unable to…" — cut to the message.
5. **Consistent tense.** Past tense for what happened ("We couldn't charge"), present imperative for the fix ("Try a different card").

**Failed payment — pattern:**
> "We couldn't charge your card. [Reason if known: e.g., "Your bank declined this transaction."] Try a different card or contact your bank."

### Empty states

Empty states are moments of potential — use them.

**Three types:**
1. **First use** — the user has never added anything. Explain the value, then give the action.
   > "You haven't saved any projects yet. Start one and it'll appear here."
2. **Zero results** — the search or filter returned nothing. Tell them why and how to broaden.
   > "No results for 'invoice 2019.' Try a different date range or check the spelling."
3. **Error empty** — content failed to load. Explain and give a retry.
   > "We couldn't load your invoices. Refresh to try again."

**Rules:**
- Never show just "No data" or "Nothing here." Always: what's missing + what to do.
- The action in an empty state should be the most useful next step, not a generic CTA.
- Tone: matter-of-fact, not apologetic. The user needs information, not sympathy.

---

## Sources

- First-party design rationale framework (MIT, author: Pranav Dalal)
- frontend-design UX-writing rules, distilled (Apache 2.0)
- jiji262 deck structural patterns, distilled (MIT)
- Nielsen (1994) usability heuristics — error message visibility (#1) and error recovery (#9)
