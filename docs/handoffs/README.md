# Continuation handoffs

Working-state snapshots for resuming an in-flight task in a fresh session when context runs
low (Rule 16). Distinct from the project handoff (`docs/HANDOFF.md`, Rule 15), which records
where the whole project stands.

- **One file per active task, keyed by branch:** `docs/handoffs/<branch>.md`. Resume the one
  matching your branch.
- **Ephemeral:** create/update when context fills; **delete when the task merges** (or move to
  `archive/` if you want the trail). Git preserves history either way.

## Create one
Copy the template and fill it in:
```bash
cp docs/handoffs/TEMPLATE.md "docs/handoffs/$(git symbolic-ref --short HEAD | tr / -).md"
```
The fields are in **[`TEMPLATE.md`](TEMPLATE.md)** — fill them so a fresh session can resume
from that file alone.
