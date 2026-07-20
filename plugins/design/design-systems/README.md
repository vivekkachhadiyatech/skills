# design-systems

Emit and maintain a project design system as a DESIGN.md artifact: 3-tier token schema, theming, accessibility-as-tokens, and a decision log.

## What It Does

- **3-Tier Token Schema**: Semantic, component, and product tokens with OKLCH color spaces.
- **Theming**: Multi-theme support with automatic token derivation and overrides.
- **Accessibility-as-Tokens**: WCAG contrast rules encoded as token constraints.
- **Decision Log**: Track design decisions and rationale alongside the system.

## Skills

- **design-systems** — Core skill to emit and update DESIGN.md artifacts.

## Quality Assurance

Contrast validation is **always delegated** to the quality-gate plugin. This plugin never self-attests.

## Sources

- google-labs-code/design.md — Apache-2.0
- Hallmark (MIT) — OKLCH 4-layer token architecture
- julianoczkowski (Apache-2.0) — Token/theming patterns
