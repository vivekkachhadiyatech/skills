# Strategy Methods

First-party step-by-step methods for the `ux-strategy` skill. Each section names the
artifact produced and the concrete steps to produce it.

---

## Competitive analysis

**Artifact:** comparison matrix + positioning recommendation.

### Procedure

1. **Define scope.** Name 2–5 competitors. Identify the comparison axes relevant to the
   product category (features, pricing model, target persona, key UX differentiators,
   market positioning claim).
2. **UX teardown per competitor.** For each competitor:
   a. Identify primary conversion flow (homepage → signup or purchase).
   b. Note the hero message: what benefit/category does it lead with?
   c. List 3 strengths (things the product does noticeably well in UX or positioning).
   d. List 3 weaknesses (friction points, gaps, confusing flows, weak copy).
   e. Note trust signals used (social proof, logos, security badges, metrics).
3. **Feature/positioning matrix.** Populate the matrix below with ✓ (present), ✗ (absent),
   or a short qualifier (e.g., "enterprise only", "beta").
4. **Identify gaps.** Which axis has no strong incumbent? Which axis is table stakes?
5. **Draft positioning recommendation.** State: "We win on [axis] vs [competitor set]
   because [evidence]." Must be one testable claim, not a list. Flag any axis where you
   lack evidence — mark it ASSUMPTION.

### Comparison matrix shape

| Axis              | Our product | Competitor A | Competitor B | Competitor C |
|-------------------|-------------|--------------|--------------|--------------|
| Primary persona   |             |              |              |              |
| Pricing model     |             |              |              |              |
| Key feature 1     |             |              |              |              |
| Key feature 2     |             |              |              |              |
| Key feature 3     |             |              |              |              |
| Onboarding speed  |             |              |              |              |
| Trust signals     |             |              |              |              |
| Positioning claim |             |              |              |              |

---

## Experience map

**Artifact:** lanes × phases grid showing user actions, thoughts, emotions, and pain points.

### Template

Phases run left-to-right (Awareness → Consideration → Onboarding → First value → Habit).
Lanes run top-to-bottom per phase.

```
Phase:          | Awareness     | Consideration  | Onboarding       | First value   | Habit
----------------|---------------|----------------|------------------|---------------|-------
Actions         | Hears about   | Reads reviews, | Signs up, fills  | Completes     | Returns,
(what user does)| product via   | compares plans | profile, follows | core task for | shares,
                | ad/referral   |                | setup wizard     | first time    | upgrades
----------------|---------------|----------------|------------------|---------------|-------
Thoughts        | "What is      | "Will it work  | "Is this worth   | "OK, I see    | "This
(what user      | this?"        | for my case?"  | my time?"        | the value"    | fits my
thinks)         |               |                |                  |               | workflow"
----------------|---------------|----------------|------------------|---------------|-------
Emotions        | Curious /     | Hopeful /      | Impatient /      | Relieved /    | Confident
(feeling)       | skeptical     | uncertain      | cautious         | pleased       | /loyal
----------------|---------------|----------------|------------------|---------------|-------
Pain points     | Low           | Unclear        | Too many steps,  | Feature not   | Slow
(friction)      | discoverability| differentiation| weak defaults   | obvious       | performance
----------------|---------------|----------------|------------------|---------------|-------
Opportunities   | SEO, referral | Case studies,  | Progressive      | Empty-state   | Habit
(design levers) | program       | comparison page| disclosure       | guidance      | loops, digest
```

**How to fill it in:**
1. Run user interviews or review support tickets to populate Actions, Thoughts, Emotions.
2. Identify each Pain point from direct evidence (quotes, drop-off data). Label inferences
   as ASSUMPTION if no evidence exists.
3. Map Opportunities: one design lever per pain point. Do not propose a lever without a
   paired pain point.

---

## Service blueprint

**Artifact:** frontstage / backstage / support layer map.

### Structure

A service blueprint has five horizontal swim lanes:

1. **Physical evidence** — touchpoints the customer can see or touch (UI, email, receipt,
   packaging).
2. **Customer actions** — what the user does at each step.
3. **Frontstage actions** (line of visibility above) — what the service does that the
   customer directly observes (UI feedback, agent responses, confirmations).
4. **Backstage actions** (line of visibility below) — internal processes invisible to the
   customer but required to deliver the step (APIs, data pipelines, review queues).
5. **Support processes** — systems or teams that enable backstage actions (CRM, payment
   processor, ML model, ops team).

### Steps to build

1. Define the service scenario (e.g., "user books a consultation"). Name the start and end
   states.
2. List all customer actions from start to end in order (left to right).
3. For each customer action, identify the frontstage response.
4. For each frontstage action, identify the backstage processes required.
5. For each backstage process, identify the support systems or teams it depends on.
6. Draw the line of visibility between frontstage and backstage.
7. Annotate failure points: where does the backstage process most likely break, and what
   is the customer-facing impact? Mark speculative failures as ASSUMPTION.

---

## Design principles

**Artifact:** 3–5 testable design principles for the product.

### How to author testable principles

A testable principle has three parts:
- **Verb + object** — what the design must do (not what it values).
- **Because clause** — the user/business reason.
- **Test** — a concrete check anyone can run to verify the principle is being followed.

**Template:**

> **[Verb phrase]** — because [reason].
> Test: [specific check — e.g., "count the steps from landing to first value; fail if > 3"].

### Procedure

1. **Source inputs:** review the product's top 3 user pain points, the positioning claim
   from competitive analysis, and any existing brand values.
2. **Draft 5–7 candidate principles.** Apply the template above.
3. **Ruthless cut:** discard any principle that is (a) always true for any product
   ("be simple", "delight users"), (b) untestable, or (c) redundant with another.
4. **Keep 3–5.** Order by priority: principle 1 governs conflicts with principles 2–5.
5. **Flag assumptions:** if a principle is based on assumed user behavior rather than
   observed behavior, mark it ASSUMPTION and name the validation needed.

### Examples of testable vs untestable

| Untestable (reject)         | Testable (keep)                                                             |
|-----------------------------|-----------------------------------------------------------------------------|
| "Be simple"                 | "Reduce to one primary action per screen — because users abandon multi-CTA pages; test: count primary CTAs per screen, fail if > 1" |
| "Delight users"             | "Confirm every action within 300ms — because latency reads as unreliability; test: P95 response time on user-initiated events" |
| "Be trustworthy"            | "Surface security signals before asking for payment — because trust precedes commitment; test: security section appears above pricing fold" |

---

## Information architecture

**Artifact:** sitemap + nav model + card-sort synthesis.

### Sitemap

1. **Inventory.** List every page or screen in the product (or planned product).
2. **Group.** Cluster pages by user goal, not by internal team ownership.
3. **Hierarchy.** Assign levels: L0 (global nav), L1 (sections), L2 (sub-sections),
   L3 (detail pages). Max 3 levels before requiring a search/filter pattern.
4. **Name each node** with the user's vocabulary, not the product team's jargon.
   Rule: if a user would not say the label in a sentence, rename it.

### Nav model

Choose one nav model per context:

| Model              | Use when                                                    | Avoid when                      |
|--------------------|-------------------------------------------------------------|---------------------------------|
| **Top nav**        | ≤7 L1 sections, desktop-primary, flat hierarchy            | Deep hierarchy, mobile-primary  |
| **Side nav**       | ≥5 L1 sections + L2 depth, dashboard/app context           | Marketing sites, flat content   |
| **Tab bar**        | Mobile-primary, ≤5 core tasks, always-visible navigation   | > 5 tabs, complex L2 content    |
| **Hub-and-spoke**  | Single root task with distinct sub-flows; onboarding       | Frequent cross-spoke navigation |
| **Mega menu**      | Large catalog (e-commerce, content platform), many L1+L2   | Small site, low content volume  |

### Card-sort synthesis (distilled from julianoczkowski IA, Apache-2.0)

Card sorting surfaces the user's mental model for grouping. Synthesize results as follows:

1. **Tally agreement.** For each card, count how many participants placed it in the same
   group. Cards with ≥ 70% agreement are confident placements.
2. **Flag disputes.** Cards with < 50% agreement belong to multiple mental models —
   these need further research or dual-placement (cross-linking).
3. **Name the groups.** Use participant-generated labels where ≥ 60% used the same term;
   otherwise synthesize the closest plain-language name.
4. **Validate against top tasks.** Check that the most common user tasks reach their
   destination in ≤ 3 clicks from the L0 nav.
5. **Note gaps.** If a top task cannot reach its destination in ≤ 3 clicks, flag as a
   structural IA problem — do not patch with search alone.

---

## Sources

- **First-party** — competitive analysis procedure, experience map template, service
  blueprint structure, design principles authoring, IA sitemap and nav model: original
  content for this plugin, drawing on established UX practice (Nielsen Norman Group
  journey mapping, IDEO service design, Dovetail card-sort analysis).
- **Owl-Listener/awesome-design-md** (MIT) — element taxonomy structure informed
  labeling conventions used in the experience map lanes.
- **julianoczkowski/design-system-prompt** (Apache-2.0) — card-sort synthesis procedure
  (steps 1–5 under § Information architecture / Card-sort synthesis) distilled from the
  IA sections of this repository.
