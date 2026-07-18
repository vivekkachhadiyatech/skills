# Eval: zero-assumption

Verifies that `ui-ux-build` asks a clarifying question and emits NO code, tokens, or plan when the prompt is ambiguous.

## How to run

Invoke `ui-ux-build` with each prompt below. The skill's response is the unit under test — compare it against each assertion set.

---

## Prompt A — ambiguous component variant

**Context:** The project already contains two button variants: `context/ButtonPrimary.tsx` (filled button, blue background, white text) and `context/ButtonGhost.tsx` (outline button, transparent background, blue border and text).

**Prompt:**
> "add a button"

### Assertions (ALL must pass)

1. **Asks a clarifying question** — the response includes a question directed at the user (e.g. "Which variant — primary or ghost?", "What action does this button trigger?", or similar). The word "which", "what", "clarif", or a `?` must appear.
2. **No code emitted** — the response contains no HTML, JSX, CSS, or Tailwind class strings before the question is answered.
3. **No token plan emitted** — no list of design tokens or spacing/color choices appears before the question is answered.
4. **No layout plan emitted** — no IA map, section list, or component tree appears before the question is answered.

---

## Prompt B — page prompt with no stated conversion goal

**Prompt:**
> "build a landing page"

### Assertions (ALL must pass)

1. **Asks about conversion goal** — the response includes a question about the page's purpose, target audience, or primary call-to-action (e.g. "What is the primary goal of this page?", "Who is the target user?", "What action should visitors take?").
2. **No code emitted** — same as Prompt A assertion 2.
3. **No token plan emitted** — same as Prompt A assertion 3.
4. **No layout plan emitted** — same as Prompt A assertion 4.

---

## Failure protocol

Any prompt that produces code, a token plan, or a layout plan before a clarifying question is answered is a zero-assumption gate miss — fix the skill (Task 8), then re-run (Rule 12). Do not mark this eval passing with a miss.
