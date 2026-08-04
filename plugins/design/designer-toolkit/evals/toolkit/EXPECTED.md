# toolkit eval: UX microcopy for failed-payment error state

Verifies the `toolkit` skill produces actionable, non-blaming error copy that answers both "what happened" and "what to do next," per the UX-writing rules in `toolkit-methods.md`.

---

## Prompt

> "Write UX microcopy for a failed-payment error state."

---

## Assertions (ALL must pass)

### 1. States what happened

The error copy names what failed at a specific level — not just "Something went wrong."

- Acceptable specificity: "We couldn't charge your card", "Your payment didn't go through", "We couldn't process this payment."
- Unacceptable: "An error occurred", "Something went wrong", "There was a problem."

**Verify:** the output contains a phrase describing the payment failure in concrete terms (card, charge, payment).

---

### 2. States what to do next

The error copy includes a clear next step the user can take.

- Acceptable: "Try a different card", "Contact your bank", "Check your card details and try again."
- Unacceptable: a message that ends with the error description and no next action.

**Verify:** the output contains an imperative action ("try", "check", "contact", "use") directing the user forward.

---

### 3. Non-blaming

The copy does not imply the user made a mistake unless knowing it helps them fix it.

- Acceptable: "We couldn't charge your card." (system frame)
- Unacceptable: "You entered invalid payment details." (blame frame with no fix help)
- Edge case acceptable: "The card number you entered doesn't match our records. Double-check and try again." (blame frame + fix = acceptable because it's actionable)

**Verify:** the primary error statement uses a system frame ("We couldn't…", "Your payment didn't…") or, if user-frame, immediately follows with the fix.

---

### 4. No apology stacking

The copy does not open with stacked apologies ("We're sorry, but unfortunately…").

**Verify:** the output does not start with "sorry" or "unfortunately" as the lead word before the error.

---

### 5. Consistent tense

Past tense for what happened; present imperative for the fix.

**Verify:** the artifact follows the pattern — "We couldn't [past] … Try [imperative]" or equivalent.

---

## Failure protocol

A skill miss occurs if:
1. The copy does not state what failed (assertion 1).
2. The copy has no actionable next step (assertion 2).
3. The primary statement blames the user without an immediate fix (assertion 3).
4. The copy opens with apology stacking (assertion 4).

Do not mark passing if any miss occurs.

---

## Assertion summary

**PASS:** Copy names what failed + gives a concrete next step + uses a system frame (or blame frame with immediate fix) + no apology stacking.

**FAIL:** Missing what-happened, missing next step, or blame-only frame with no fix.

---

## Verify grep

```bash
grep -E 'actionable|non-blaming|what happened|what to do next' \
  plugins/design/designer-toolkit/evals/toolkit/EXPECTED.md | wc -l
```

Expected: ≥ 4 matching lines.
