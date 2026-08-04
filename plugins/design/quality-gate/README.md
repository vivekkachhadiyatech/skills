# quality-gate

Deterministic design quality gate for the design suite. The single home of automated checking — other design plugins call it; nothing self-attests.

## What It Does

- **WCAG Contrast**: Automated contrast validation on design tokens and rendered DOM.
- **design.md Lint**: Token name and property linting against Google's design.md spec via CLI.
- **Lighthouse a11y**: Chrome DevTools-driven accessibility audits on rendered pages.
- **Anti-pattern Rules**: grep-checkable rule sets (distilled from higgsfield and emilkowalski).

## Skills

- **gate** — Core quality gate skill. Called by other plugins to validate designs, tokens, and DOM accessibility.

## Dependencies

- `design.md` CLI — Google Labs design linter (Apache-2.0)
- `chrome-devtools` — Lighthouse a11y runner

## Sources

- google-labs-code/design.md — Apache-2.0
- higgsfield-ai/skills — MIT
- emilkowalski/skills — MIT
