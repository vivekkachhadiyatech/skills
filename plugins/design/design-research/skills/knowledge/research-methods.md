# Research Methods

First-party procedures for user research. Each section is a runnable method.
Apply the evidence-grounding gate: cite evidence or flag as `[ASSUMPTION: ...]` — never invent findings.

---

## Personas & empathy maps

### Purpose
Turn research data into shared mental models of who you are designing for.
Personas without evidence are fiction; they must trace back to real data.

### Evidence-based persona template

```
Persona name: [composite label, not a made-up first name without basis]
Source data: [interviews n=X; survey n=Y; analytics segment Z]

Demographics (only include if data-backed):
  - Role / context of use
  - Environment (device, setting, time-of-day if relevant)

Goals (what they are trying to accomplish — stated in their words where possible):
  1.
  2.

Frustrations (pain points observed or reported — cite source):
  1.
  2.

Behaviours (what they actually do, not what they say they do):
  - [observed behaviour] — [source: usability session / analytics / interview]

Mental model (how they think about the domain):
  - [key belief or assumption the user holds]

Quote (real verbatim or clearly labelled composite):
  "[verbatim or COMPOSITE from sessions on <date>]"

What they need from this product:
  [one sentence — the job this product does for them]
```

**Do not invent** demographics, quotes, or frustrations. If a field cannot be filled
from data, mark it `[ASSUMPTION: needs research]`.

### Empathy map quadrants

Run after interviews / observation. Four quadrants around a central user:

| Quadrant    | Question                                              | Source                        |
|-------------|-------------------------------------------------------|-------------------------------|
| **Says**    | What did they say verbatim?                           | Direct quotes from sessions   |
| **Thinks**  | What might they be thinking but not saying?           | Inference — flag as assumption|
| **Does**    | What observable actions did they take?                | Observation / analytics       |
| **Feels**   | What emotional state did they display or describe?    | Tone, body language, words    |

Centre: **Who is this person and what are they trying to do?**

Fill the map from session data before synthesising into a persona.

---

## Journey maps & JTBD

### Journey map structure

A journey map plots a user's experience across phases and lanes.

**Phases** (columns) — the stages of the experience (e.g., Aware → Consider →
Purchase → Onboard → Habitual use → Renewal/Exit).

**Lanes** (rows):

| Lane              | What to capture                                         |
|-------------------|---------------------------------------------------------|
| Actions           | Steps the user takes in this phase                     |
| Touchpoints       | Channels / surfaces they interact with                 |
| Thoughts          | What they are thinking (cite or flag as assumption)    |
| Emotions          | Emotional state — use a sentiment scale (😞 → 😊)      |
| Pain points       | Friction, confusion, or failure moments                |
| Opportunities     | Design or content interventions that could help        |

**Procedure:**
1. Define scope: which user, which end-to-end experience.
2. List phases from data (interviews, analytics, support tickets).
3. Fill each lane per phase — one cell per intersection.
4. Mark every inferred cell `[ASSUMPTION: ...]`.
5. Highlight the highest-pain phase — that is the starting design target.

### JTBD (Jobs-to-be-Done) statement form

> When [situation], I want to [motivation / action], so I can [expected outcome].

Examples of well-formed JTBD statements:
- "When I receive a large CSV from finance, I want to spot anomalies immediately, so I can flag errors before the Monday report."
- "When I'm choosing a gym, I want to trial it for free, so I can decide without committing money."

**Rules for JTBD statements:**
- The situation is real context (not a persona attribute).
- The motivation describes the functional job, not the feature.
- The outcome is the result the user cares about, not the solution.
- Do not embed a specific UI or product into the statement.

Write one JTBD per core job. Validate by asking: could a different product or
no-product-at-all satisfy this job? If yes, the statement is correctly product-agnostic.

---

## Interviews

### Semi-structured interview protocol

A semi-structured interview has a guide but allows the interviewer to follow threads.
The goal is to hear the participant's experience in their words — not to confirm hypotheses.

---

#### Opening (2–3 min)

Script:
> "Thank you for making time. I'm [name]. I'm researching [topic area — no product
> framing]. There are no right or wrong answers; we're here to learn from your experience.
> I may take notes or record — is that okay? You can stop at any time."

Steps:
1. Confirm consent and recording permission.
2. State that you are not testing them — you are learning from them.
3. Silence your phone; close irrelevant tabs.

---

#### Warm-up (3–5 min)

Goal: build rapport; get the participant talking freely before core questions.

Questions:
- "Tell me a bit about your role and what a typical day looks like."
- "How long have you been doing [relevant activity]?"
- "Walk me through the last time you [relevant context]."

**Do not** ask about opinions or the product yet. Keep it biographical.

---

#### Core open questions (15–20 min)

Write 5–8 questions before the session. Order from broad to specific.
Each question should open a thread — not close it.

Template open questions (adapt to your research topic):
1. "Tell me about the last time you [behaviour under study]."
2. "What were you trying to accomplish when [situation]?"
3. "Walk me through what happened, step by step."
4. "What made that [hard / easy / confusing]?"
5. "What did you do when [friction moment]?"
6. "How did you feel at that point?"
7. "What would need to be true for you to [desired behaviour]?"
8. "Is there anything about [topic] we haven't covered that feels important?"

---

#### Laddering (throughout core section)

Laddering probes surface the *why* beneath the surface answer.

| Probe type        | When to use                                    | Example                                      |
|-------------------|------------------------------------------------|----------------------------------------------|
| **Elaboration**   | Answer is too brief                            | "Can you tell me more about that?"           |
| **Example**       | Abstract answer                                | "Can you give me a specific example?"        |
| **Echo**          | Interesting word or phrase                     | "You said 'frustrating' — what made it feel that way?" |
| **Why**           | You have a surface behaviour                   | "Why did you decide to do it that way?"      |
| **So what**       | You have a consequence                         | "What did that mean for you?"               |
| **Contrast**      | Surprising choice                              | "How does that compare to how you used to do it?" |

Use silence: wait 3–5 seconds after an answer before probing. Most useful additions
come in the pause.

---

#### Close (3–5 min)

Script:
> "We're coming up on time. Is there anything else about [topic] that feels important
> that I haven't asked about?"
> "If you could change one thing about [experience], what would it be?"
> "Who else do you think I should talk to?"

Steps:
1. Thank the participant.
2. Explain how findings will be used (high level, no promises).
3. Ask for referrals to other potential participants.
4. Stop the recording, confirm their preferred follow-up contact if needed.

---

#### Do and don't

| Do                                                            | Don't                                                          |
|---------------------------------------------------------------|----------------------------------------------------------------|
| Ask about past behaviour and real events                      | Ask hypothetical future questions ("Would you use a feature that…") |
| Use silence as a probe                                        | Fill silences immediately                                      |
| Follow surprising threads                                     | Stick rigidly to guide order when a better thread opens       |
| Paraphrase back to confirm: "So you're saying…"               | Put words in their mouth: "So you found it easy, right?"      |
| Ask "what" and "how" and "tell me about"                      | Ask leading questions that signal the expected answer          |
| Separate observation from interpretation in notes             | Write interpretations as facts during the session             |
| Ask one question at a time                                    | Stack two questions together ("Was it fast and did you like it?") |

**No leading questions.** A leading question contains the expected answer:
- Leading: "Was the checkout process confusing?" → implies it should be.
- Neutral: "Tell me about your experience with the checkout." → opens the thread.

---

### Analysis after interviews

1. Transcribe or review notes within 24 hours — memory decays.
2. Extract raw observations (quotes, behaviours) into a spreadsheet — one row per observation.
3. Affinity cluster: group observations by theme without forcing categories.
4. Write JTBD statements and persona updates from clusters.
5. Flag every inference as `[ASSUMPTION: needs more data]` until corroborated by ≥2 participants.

---

## Surveys

### When to use surveys

Surveys measure breadth (how many, how often) after qualitative research has surfaced
the right questions. Do not use surveys to discover what to ask — use interviews first.

### Question-type selection

| Question type         | Use when                                                   | Pitfall                                      |
|-----------------------|------------------------------------------------------------|----------------------------------------------|
| **Likert scale**      | Measuring attitude / satisfaction (5 or 7 points)         | Middle-option bias; needs balanced anchors   |
| **Rating scale**      | Quick numeric signal (NPS, CSAT, SUS)                      | Anchoring effects across cultures            |
| **Multiple choice**   | Known, exhaustive category set                            | Omitting valid options forces wrong answers  |
| **Rank ordering**     | Priority among known options                              | Cognitively expensive; limit to ≤7 items    |
| **Open text**         | Capturing verbatim reasons or surprises                    | Low completion; hard to aggregate            |
| **Dichotomous (Y/N)** | Simple binary screening                                   | No nuance; fine for screeners only           |

### Sample-size rule of thumb

For a confidence interval of ±5% at 95% confidence with a 50/50 distribution:
- ~385 responses needed from an infinite population.
- For smaller populations, use the finite-population correction: n_adj = n / (1 + (n−1)/N).
- For early-stage directional signals (not decisions), 30–50 responses often suffice — but
  label outputs as directional, not statistically conclusive.

### Bias avoidance checklist

- [ ] **No double-barrelled questions** — "Was it fast and easy?" → split into two.
- [ ] **No leading questions** — "How satisfied were you with our excellent support?" → remove the adjective.
- [ ] **Balanced Likert anchors** — equal positive and negative options; label all points.
- [ ] **Randomise option order** — for preference or rank questions, rotate to counter primacy bias.
- [ ] **Include "N/A" or "doesn't apply"** — never force an answer that doesn't fit.
- [ ] **Test the survey** on 3–5 people before deploying — confusion surfaces in pilot, not in results.
- [ ] **State the purpose** — respondents who know why give more honest answers.
- [ ] **Keep it short** — completion rate drops sharply above 10 minutes; cut every non-essential question.

---

## Usability testing & heuristics

### Moderated usability test protocol

#### Setup

- **Participants:** 5 per user segment saturates most finding categories (Nielsen & Landauer
  1993 — 5 users find ~85% of usability problems in a single round).
- **Tasks:** 3–7 tasks per session; each derived from a core JTBD.
- **Task wording:** Scenario-based, not instruction-based.
  - Instruction (bad): "Click the 'Add to cart' button."
  - Scenario (good): "You've decided to buy the blue running shoes in size 10. Go ahead."
- **Metrics per task:** Task completion (binary), time-on-task, errors, think-aloud observations.

#### Session structure

1. **Introduction (5 min):** Consent; explain think-aloud; confirm recording permission.
2. **Warm-up task (2–3 min):** Unrelated practice task to acclimatise to think-aloud.
3. **Core tasks (30–45 min):** Present tasks one at a time on a printed scenario card.
4. **Post-task probe (1–2 min per task):** "What were you expecting to happen there?"
5. **Post-session questionnaire (5 min):** SUS or SEQ (see below).
6. **Debrief (5 min):** "Was there anything that surprised you?" Open floor.

#### Think-aloud method

Instruct participants: "Please think out loud — say whatever is in your mind as you work
through the task. There are no wrong things to say."

Facilitator role during tasks:
- Stay neutral: do not help, confirm, or hint.
- Probe on silence: "What are you thinking right now?" — not "Are you stuck?"
- Note observations verbatim; interpretation comes later.

#### SUS (System Usability Scale) — Brooke 1996

Ten alternating-polarity statements on 5-point Likert scales (Strongly Disagree → Strongly Agree):

1. I think that I would like to use this system frequently.
2. I found the system unnecessarily complex.
3. I thought the system was easy to use.
4. I think that I would need the support of a technical person to be able to use this system.
5. I found the various functions in this system were well integrated.
6. I thought there was too much inconsistency in this system.
7. I would imagine that most people would learn to use this system very quickly.
8. I found the system very cumbersome to use.
9. I felt very confident using the system.
10. I needed to learn a lot of things before I could get going with this system.

**Scoring:** odd items: score − 1; even items: 5 − score. Sum × 2.5 = SUS score (0–100).
Benchmark: ≥68 = above average; ≥80 = excellent; <51 = poor (Bangor et al. 2009).

#### SEQ (Single Ease Question) — Sauro & Dumas 2009

After each task, ask: "Overall, how would you rate the difficulty of this task?"
7-point scale: 1 (Very Difficult) → 7 (Very Easy).
Average per task. Benchmark: ≥5.5 indicates acceptable ease.

---

### The 10 Nielsen heuristics

Re-derived from primary source: Nielsen, J. (1994). "10 Usability Heuristics for User
Interface Design." Nielsen Norman Group.

1. **Visibility of system status** — The system should always keep users informed about what
   is going on, through appropriate feedback within reasonable time. (Nielsen 1994, H1)

2. **Match between system and the real world** — The system should speak the users' language,
   with words, phrases, and concepts familiar to the user rather than system-oriented terms.
   Follow real-world conventions, making information appear in natural and logical order. (H2)

3. **User control and freedom** — Users often choose system functions by mistake and will need
   a clearly marked "emergency exit" to leave the unwanted state without having to go through
   an extended dialogue. Support undo and redo. (H3)

4. **Consistency and standards** — Users should not have to wonder whether different words,
   situations, or actions mean the same thing. Follow platform conventions. (H4)

5. **Error prevention** — Even better than good error messages is a careful design which
   prevents a problem from occurring in the first place. Either eliminate error-prone conditions
   or check for them and present users with a confirmation option before they commit. (H5)

6. **Recognition rather than recall** — Minimize the user's memory load by making objects,
   actions, and options visible. The user should not have to remember information from one
   part of the dialogue to another. Instructions for use of the system should be visible or
   easily retrievable whenever appropriate. (H6)

7. **Flexibility and efficiency of use** — Accelerators — unseen by the novice user — may
   often speed up the interaction for the expert user such that the system can cater to both
   inexperienced and experienced users. Allow users to tailor frequent actions. (H7)

8. **Aesthetic and minimalist design** — Dialogues should not contain irrelevant or rarely
   needed information. Every extra unit of information in a dialogue competes with the relevant
   units of information and diminishes their relative visibility. (H8)

9. **Help users recognize, diagnose, and recover from errors** — Error messages should be
   expressed in plain language (no codes), precisely indicate the problem, and constructively
   suggest a solution. (H9)

10. **Help and documentation** — Even though it is better if the system can be used without
    documentation, it may be necessary to provide help and documentation. Any such information
    should be easy to search, focused on the user's task, list concrete steps to be carried out,
    and not be too large. (H10)

(Source: Nielsen 1994 — see ## Sources. Re-derived; not copied from any third-party repository.)

---

### Fitts's law

**Primary source:** Fitts, P. M. (1954). "The information capacity of the human motor system
in controlling the amplitude of movement." *Journal of Experimental Psychology*, 47(6), 381–391.

**Statement:** The time to acquire a target is a function of the distance to and size of the
target. Formally:

> T = a + b · log₂(2D / W)

Where T = movement time, D = distance from starting point to target centre, W = width of
the target along the axis of movement, and a, b are empirically fitted constants.

**Design implication:** Targets that are used frequently or require fast acquisition should
be large and/or close to where the user's pointer naturally rests. Small, distant buttons
are slow to hit and error-prone. Edge and corner targets are effectively infinite in size
in one dimension (pointer stops at the screen edge) — a key reason menu bars live at
screen edges.

**Application checklist:**
- [ ] Primary actions (submit, confirm) are larger than secondary actions.
- [ ] Destructive actions (delete) are smaller and/or distant from common action targets.
- [ ] Touch targets meet minimum size (44×44 pt per Apple HIG; 48×48 dp per Material).
- [ ] Pointer resting position is considered when placing the most frequent next action.

---

### Hick's law

**Primary source:** Hick, W. E. (1952). "On the rate of gain of information." *Quarterly
Journal of Experimental Psychology*, 4(1), 11–26.

**Statement:** The time to make a decision among n equally probable alternatives increases
logarithmically with the number of choices:

> T = b · log₂(n + 1)

Where T = reaction time, n = number of equally probable alternatives, b is an empirically
fitted constant. (The "+1" accounts for the null option of doing nothing.)

**Design implication:** Reducing the number of visible choices at any decision point speeds
up user action. This does not mean "always fewer choices" — it means structure choices to
minimise the effective n at each step (progressive disclosure, categorisation, defaults).

**Application checklist:**
- [ ] Navigation menus group items so the user chooses a category before an item (reduces n).
- [ ] Default selections are pre-filled for the most common case.
- [ ] Rare/advanced options are progressively disclosed rather than shown upfront.
- [ ] Onboarding limits visible options per screen to avoid decision paralysis.

---

## Sources

**Primary sources (re-derived / stated from originals):**

- Nielsen, J. (1994). "10 Usability Heuristics for User Interface Design." Nielsen Norman
  Group. https://www.nngroup.com/articles/ten-usability-heuristics/
  *(10 heuristics in § Usability testing re-derived from this source. Not copied from
  any third-party repository.)*

- Fitts, P. M. (1954). "The information capacity of the human motor system in controlling
  the amplitude of movement." *Journal of Experimental Psychology*, 47(6), 381–391.

- Hick, W. E. (1952). "On the rate of gain of information." *Quarterly Journal of
  Experimental Psychology*, 4(1), 11–26.

**Secondary references (methods & scoring benchmarks):**

- Nielsen, J. & Landauer, T. K. (1993). "A mathematical model of the finding of usability
  problems." *Proceedings of INTERCHI*, 206–213. (5-user rule.)

- Brooke, J. (1996). "SUS: A 'quick and dirty' usability scale." In P. W. Jordan et al.
  (Eds.), *Usability Evaluation in Industry*. London: Taylor & Francis, 189–194.

- Bangor, A., Kortum, P., & Miller, J. (2009). "Determining what individual SUS scores
  mean: Adding an adjective rating scale." *Journal of Usability Studies*, 4(3), 114–123.

- Sauro, J. & Dumas, J. S. (2009). "Comparison of three one-question, post-task usability
  questionnaires." *Proceedings of CHI 2009*, 1599–1608.

**Structural reference (NOT the source of heuristics/laws):**

- Owl-Listener/awesome-design-md (MIT) — taxonomy structure distilled for labeling
  conventions. License: MIT. No content copied verbatim.
