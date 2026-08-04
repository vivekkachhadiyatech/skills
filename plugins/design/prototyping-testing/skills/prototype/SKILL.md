---
name: prototype
description: "Given a design question or stage, choose the correct fidelity (paper/wireframe/hi-fi/coded) from the fidelity ladder and produce a concise prototype brief or artifact at that fidelity. Never builds a higher-fidelity artifact than the question requires."
---

Read `../knowledge/testing-methods.md` § Prototyping fidelity ladder before producing output.

## Step 1 — Identify the question

Determine what design question the prototype must answer:

- Concept / flow validity → paper
- IA / navigation → wireframe
- Visual design / motion → hi-fi
- Interaction edge cases / real data / handoff → coded

If the question is ambiguous, ask: "What specific design question does this prototype need to answer?"

## Step 2 — Select fidelity

Apply the fidelity ladder. Pick the lowest rung that answers the question. State the chosen fidelity and why.

Check for mismatch signals (listed in testing-methods.md) and flag if the requester has pre-selected a fidelity that is higher or lower than the question warrants.

## Step 3 — Produce the artifact brief

For the selected fidelity, produce a brief that contains:

| Field | Content |
|-------|---------|
| Fidelity | paper / wireframe / hi-fi / coded |
| Question answered | One sentence |
| Scope | Screens or flows included |
| Out of scope | What is explicitly excluded |
| Key decisions to test | 2–4 specific hypotheses or design decisions |
| Success signal | How you'll know the prototype answered the question |

For **paper**: produce a screen-by-screen sketch description (words only — describe layout, key elements, and user actions).

For **wireframe**: produce annotated wireframe descriptions: element, purpose, and interaction note per screen.

For **hi-fi**: produce a component and token list, interaction spec, and motion notes (if any).

For **coded**: produce an implementation checklist: components to build, data fixtures needed, edge cases to exercise, acceptance criteria.

## Step 4 — State the next rung

End with one line: "Next rung: [fidelity] — when [condition that would justify upgrading]."

If already at coded, state: "No higher rung — verify with `verify` skill on the live URL."
