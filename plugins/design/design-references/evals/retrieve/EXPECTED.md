# Retrieve Eval: Developer-Tools Startup (Calm/Technical Vibe)

**Prompt:** "developer-tools startup, calm/technical vibe"

**Success Criteria:**
- `retrieve` returns ≥3 references
- References come from ≥2 **DISTINCT sources** (not all from the same brand family)
- Each reference is tagged with relevant axes (industry, mood, style, etc.)
- Each reference includes a clear rationale explaining why it was picked
- Output states the specific design move or idea to extract from each reference

---

## Expected Output Structure

The `retrieve` skill should return a numbered list with this format:

```
1. **[Brand Name]** — [One-line vibe/description]
   Matched tags: [which axes matched the request, e.g., industry=dev-tool, mood=calm, style=minimal]
   Extract: [Specific design move or idea to borrow — not the whole aesthetic, one concrete thing]

2. **[Brand Name]** — [One-line vibe/description]
   Matched tags: [relevant axes]
   Extract: [Specific idea]

3. **[Brand Name]** — [One-line vibe/description]
   Matched tags: [relevant axes]
   Extract: [Specific idea]

[... additional entries if ≥4 are returned ...]
```

---

## Sample Acceptable Output

For "developer-tools startup, calm/technical vibe", a valid response might include:

1. **Linear** — Dev-tool minimal, electric violet accent, surgical motion
   Matched tags: industry=dev-tool, mood=calm, style=minimal, motion-intensity=subtle
   Extract: Keyboard-first UX hint (⌘K) in header; micro-animations at 100–150ms with spring easing on state changes

2. **Vercel** — Deploy-speed dark, monochrome precision
   Matched tags: industry=dev-tool, mood=calm, style=minimal, density=comfortable
   Extract: Monochrome absolutism with depth through subtle border + shadow on dark surfaces instead of color

3. **Raycast** — macOS launcher elite, frosted glass, instant-response feel
   Matched tags: industry=dev-tool, mood=calm, motion-intensity=subtle, style=minimal
   Extract: Frosted glass launcher with backdrop-filter blur + translucent surface; instant keyboard search with no loading state

**Distinctness Check:** Linear, Vercel, and Raycast are three distinct aesthetic approaches:
- Linear: violet accent on dark, editorial micro-animations
- Vercel: pure monochrome (white/gray/black only), infrastructural
- Raycast: frosted glass with macOS native feel, launcher-specific

---

## Adding a Reference

The eval also verifies the add-a-reference workflow:

1. Create a new `.design.md` file in `plugins/design/design-references/skills/knowledge/references/`
2. Run `bash plugins/design/design-references/scripts/sync-refs.sh` to rebuild `INDEX.md` and `full.md`
3. The new entry should appear in the `INDEX.md` reference table with tags

**Example:** A `.design.md` file for a new dev-tool brand:

```markdown
# NewTool

Palette: ...
Type: ...
Spacing/radius: ...
Signature move: ...
Use when: Dev tools, technical startups, ...

tags:
  industry: [dev-tool]
  mood: [calm]
  style: [minimal]
```

After re-indexing, the entry should appear in `INDEX.md` under the reference index table.

---

## Assertion Checklist

- [ ] Output includes ≥3 references
- [ ] References come from ≥2 distinct sources (visual/aesthetic families differ)
- [ ] Each reference has matched tags listed
- [ ] Each reference includes a specific extraction point (not generic praise)
- [ ] Add-a-reference workflow is documented and testable
- [ ] New `.design.md` entries appear in `INDEX.md` after sync
