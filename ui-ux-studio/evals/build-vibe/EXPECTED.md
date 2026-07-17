# Expected output — build-vibe (Linear-style dashboard header)

**Prompt used:** "Build a Linear-style dashboard header in React+Tailwind."

The `ui-ux-build` skill output MUST satisfy all of the following assertions:

- **Names the vibe** — the response explicitly names "Linear" as the chosen reference vibe before or within the component.
- **Applies ≥ 3 craft rules** — the output applies at least three named craft rules from the skill's rulebook, e.g. modular type scale, layered shadow, dark mode palette, accent color usage, or spacing rhythm. The rules must be stated in the response, not just implied.
- **Zero anti-boring guardrail hits** — the response states that no anti-boring guardrail was triggered (no flat monochrome, no default-gray, no lorem ipsum, no unstyled skeleton).
- **React + Tailwind output** — the component is emitted as JSX (`.jsx` / `.tsx` syntax) with Tailwind utility classes; plain HTML/CSS is not acceptable since the stack was explicitly named.
