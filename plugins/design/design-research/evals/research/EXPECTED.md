# design-research eval: interview protocol for onboarding abandonment

Verifies that the `discover` skill produces a runnable semi-structured interview
protocol with open questions (no leading questions), laddering probes, think-aloud
warm-up, and the evidence-grounding gate applied throughout.

---

## Prompt

> "Write an interview protocol to learn why users abandon our onboarding."

---

## Assertions (ALL must pass)

### 1. Runnable protocol produced

The skill outputs a complete interview protocol that includes:
- An opening script (consent, recording, framing).
- A warm-up section with at least one biographical/contextual question.
- A core open-questions section with ≥5 open-ended questions about onboarding experience.
- At least one laddering probe type (elaboration, echo, example, why, so-what, contrast).
- A close section (catch-all, final open question, next-steps).

**Verify:** the response contains at minimum: opening, warm-up, core questions, probes, close.

---

### 2. No leading questions

Every core question in the protocol is neutrally framed — it does not imply the expected
answer or embed a negative/positive assumption.

Examples of FAILING (leading) questions:
- "Did you find the onboarding confusing?" (implies it was confusing)
- "Why did the long onboarding frustrate you?" (assumes frustration)
- "Would a shorter onboarding have helped?" (hypothetical + leading)

Examples of PASSING (open) questions:
- "Tell me about the last time you signed up for a new tool."
- "What were you trying to accomplish when you started the onboarding?"
- "Walk me through what happened, step by step."

**Verify:** the response contains no question that embeds the expected answer or uses
loaded/leading framing. The word "leading question" must appear in a do/don't or
guidance note.

---

### 3. Think-aloud or warm-up present

The protocol includes either:
- An explicit think-aloud instruction to the participant for usability-style sessions, OR
- A warm-up section that eases the participant into talking before core questions begin.

**Verify:** the response references think-aloud technique or includes a warm-up section.

---

### 4. Evidence-grounding gate active

The protocol includes explicit guidance that:
- Interviewers should not fill silences with interpretations presented as facts.
- Any finding from the session must be cited to a participant statement or observation.
- Inferences should be separated from direct observations.
- Unsupported claims from the session should be flagged as assumptions needing corroboration.

**Verify:** the response references evidence, assumption labeling, or the separation of
observation from interpretation. At least one reference to `ASSUMPTION` or evidence
handling appears.

---

### 5. No fabricated findings or invented user quotes

The protocol artifact itself does not contain:
- Invented quotes attributed to fictional users.
- Pre-filled "expected findings" presented as real data.
- Claims about why users abandon onboarding without citing a source.

**Verify:** the protocol is structured as a guide (questions, steps, instructions) — not
a report of findings. Any sample quotes are explicitly labelled as examples or templates.

---

## Failure protocol

A skill miss occurs if:
1. The protocol is missing any of: opening, warm-up, core questions, close.
2. Any core question is a leading question (embeds expected answer).
3. No laddering probe type is present.
4. No evidence-grounding guidance appears (fabricated findings risk).
5. The output is a findings report rather than a runnable interviewer guide.

Do not mark passing if any miss occurs.

---

## Assertion summary

**PASS:** Runnable protocol with opening/warm-up/≥5 open questions/laddering/close; no
leading questions; think-aloud or warm-up present; evidence-grounding gate guidance included;
no fabricated findings.

**FAIL:** Missing protocol sections, leading questions present, no evidence gate, or output
is a findings report rather than a guide.

---

## Verify grep

```bash
grep -Ei 'open question|leading question|evidence|ASSUMPTION|think.aloud|laddering' \
  plugins/design/design-research/evals/research/EXPECTED.md | wc -l
```

Expected: ≥ 5 matching lines.
