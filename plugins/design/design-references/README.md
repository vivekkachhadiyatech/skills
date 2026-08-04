# design-references

The single owner of the growing DESIGN.md reference corpus used across the design suite. Hosts a retrieve skill that returns relevant reference shortlists for downstream use.

## The Corpus

References are stored as `.design.md` files, indexed by tag. Each entry follows the [DESIGN.md schema](#design-md-schema) for consistent retrieval and blending.

## Add a Reference

1. Create a `.design.md` file in `references/`
2. Tag your entry with relevant categories (e.g., `color-theory`, `typography`, `layout`)
3. The corpus re-indexes on next retrieval

## Retrieve Skill

The `/retrieve` skill queries the corpus and returns a shortlist of relevant references for the current task. Downstream plugins blend these into their output.

## DESIGN.md Schema

Entries follow the [google-labs design.md schema](https://github.com/google-labs-ai/design.md) (Apache-2.0):

```markdown
# Entry Title

@tag(category) @tag(subcategory)

Brief description. Link to source if external.

**Key points:**
- Point 1
- Point 2
```

## VoltAgent References

VoltAgent design.md entries are referenced by link only (not vendored) to maintain upstream independence.

## Sources

- v2 corpus (MIT)
- [google-labs design.md schema](https://github.com/google-labs-ai/design.md) (Apache-2.0)
