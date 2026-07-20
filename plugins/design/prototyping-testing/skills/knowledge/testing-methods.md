# Testing Methods

## Prototyping fidelity ladder

Choose the lowest fidelity that answers the current question. Higher fidelity costs more
time and anchors reviewers on aesthetics rather than flows.

| Fidelity | Medium | When to use |
|----------|--------|-------------|
| **Paper** | Sketches, sticky notes | Early concept validation; divergent exploration; stakeholder alignment before any tool investment. Answer: "Is this the right problem / flow?" |
| **Wireframe** | Grayscale digital (Figma, Balsamiq) | Information architecture, layout logic, navigation hierarchy. Answer: "Can users find what they need?" Aesthetic opinions are still suppressed. |
| **Hi-fi** | Pixel-accurate visual design, real copy, final tokens | Visual design validation, motion intent, stakeholder sign-off. Answer: "Does this look and feel right?" Use only after IA is confirmed. |
| **Coded** | Working component or page in the production stack | Interaction edge cases, performance, real-data rendering, handoff verification. Answer: "Does this work in the real environment?" |

**Progression rule:** do not skip rungs under time pressure — a hi-fi prototype on a broken
IA wastes revision cycles. Confirm the lower rung before investing in the next.

**Fidelity mismatch signals:**
- Paper when you need real-data rendering → upgrade to coded.
- Hi-fi when IA is unsettled → downgrade to wireframe.
- Coded when you are still exploring concepts → downgrade to paper.

---

## Heuristic evaluation

Re-derived from Nielsen (1994). Apply to any interface: prototype, live page, or flow.

### The 10 heuristics

1. **Visibility of system status** — The system always keeps users informed about what is
   going on, through appropriate feedback within reasonable time.

2. **Match between system and real world** — The system speaks the users' language, with
   words, phrases, and concepts familiar to the user, rather than system-oriented terms.
   Follows real-world conventions, making information appear in a natural and logical order.

3. **User control and freedom** — Users often choose system functions by mistake and will
   need a clearly marked "emergency exit" to leave the unwanted state without having to go
   through an extended dialogue. Support undo and redo.

4. **Consistency and standards** — Users should not have to wonder whether different words,
   situations, or actions mean the same thing. Follow platform and industry conventions.

5. **Error prevention** — Even better than good error messages is a careful design which
   prevents a problem from occurring in the first place. Either eliminate error-prone
   conditions or check for them and present users with a confirmation option before they
   commit to the action.

6. **Recognition rather than recall** — Minimize the user's memory load by making objects,
   actions, and options visible. The user should not have to remember information from one
   part of the dialogue to another. Instructions for use of the system should be visible or
   easily retrievable whenever appropriate.

7. **Flexibility and efficiency of use** — Accelerators — unseen by the novice user — may
   often speed up the interaction for the expert user such that the system can cater to both
   inexperienced and experienced users. Allow users to tailor frequent actions.

8. **Aesthetic and minimalist design** — Dialogues should not contain irrelevant or rarely
   needed information. Every extra unit of information in a dialogue competes with the
   relevant units of information and diminishes their relative visibility.

9. **Help users recognize, diagnose, and recover from errors** — Error messages should be
   expressed in plain language (no codes), precisely indicate the problem, and constructively
   suggest a solution.

10. **Help and documentation** — Even though it is better if the system can be used without
    documentation, it may be necessary to provide help and documentation. Any such information
    should be easy to search, focused on the user's task, list concrete steps to be carried
    out, and not be too large.

### Severity scale (Nielsen 1994)

| Score | Label | Meaning |
|-------|-------|---------|
| 0 | Not a usability problem | Agree it is cosmetic; no fix needed. |
| 1 | Cosmetic only | Fix only if time permits; does not affect task completion. |
| 2 | Minor | Low priority; causes friction but user can work around. |
| 3 | Major | High priority; significantly impairs task completion. |
| 4 | Usability catastrophe | Fix before ship; blocks task completion or causes severe errors. |

### Evaluation procedure

1. Walk through the interface as a user completing a representative task.
2. For each observation, identify which heuristic(s) it violates.
3. Assign a severity 0–4.
4. **For contrast and a11y findings: DELEGATE to `quality-gate:gate`.** Do not estimate
   contrast ratios; do not self-attest a11y conformance. Call `quality-gate:gate` and
   surface its binary verdict and findings table verbatim.
5. Compile findings in the output table (heuristic number, description, severity, location,
   recommended fix).
6. Sort by severity descending (4 → 0).

### Out of scope

- A/B test statistical analysis (significance, sample size, p-values) — not this plugin.
- Moderated usability study logistics (recruitment, consent, observation protocols) — not
  this plugin. See design-research for user research methods.

---

## Verification

Browser QA via chrome-devtools Lighthouse. Deterministic; model does not estimate scores.

### Procedure

1. Invoke the `verify` skill with a live URL.
2. The skill calls chrome-devtools MCP `lighthouse_audit` with categories `["accessibility", "performance"]`.
3. Parse the returned audit JSON:
   - `categories.accessibility.score` × 100 → a11y score (pass ≥ 90).
   - `categories.performance.score` × 100 → perf score (pass ≥ 70).
   - Surface all failing audits from `audits` where `score < 1` and `scoreDisplayMode` is
     not `"informative"` or `"manual"`.
4. Report findings as a table: audit ID, description, score, impact.
5. If chrome-devtools MCP is unavailable, FAIL LOUD: "chrome-devtools MCP unavailable —
   cannot run Lighthouse. Verify did NOT pass." Do not estimate or approximate.

### Thresholds

| Category | Pass threshold |
|----------|----------------|
| Accessibility | ≥ 90 |
| Performance | ≥ 70 |

Scores below threshold are a FAIL. Scores at or above are a PASS. No partial credit.

---

## Sources

- Nielsen, J. (1994). Heuristic evaluation. In Nielsen, J., and Mack, R.L. (Eds.),
  *Usability Inspection Methods*. John Wiley & Sons. Primary source for heuristics and
  severity scale; content re-derived, not copied verbatim.
- Nielsen Norman Group. (2024). 10 Usability Heuristics for User Interface Design.
  https://www.nngroup.com/articles/ten-usability-heuristics/ (first-party; accessed 2026).
- Nielsen Norman Group. (2024). How to Rate the Severity of Usability Problems.
  https://www.nngroup.com/articles/how-to-rate-the-severity-of-usability-problems/
