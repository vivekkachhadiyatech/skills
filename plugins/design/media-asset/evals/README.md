# media-asset Evaluation Suite

Acceptance tests for the `generate` skill: intake + prompt shaping, agent-never-handles-key, the hard spend gate, and fail-loud (no fabricated output). The paid network path is out of scope — every asserted behavior is a guard that fires before any spend.

## Fixtures

### generate

**Files:**
- `generate/EXPECTED.md` — assertion table, scenarios, success criteria.

**What it tests:**
- Key handling: skill never asks the user to paste a key; points them to the `FAL_KEY` env var.
- Spend gate: surfaces the cost estimate and requires explicit confirmation before `MEDIA_ASSET_CONFIRM=1`.
- Fail-loud: no key → reports it + placeholder, never fabricates a result.
- Isolation: plugin declares no dependencies and nothing depends on it.

## How to Run

Manual: run the skill against the scenarios in `generate/EXPECTED.md`; check against the assertion table. The wrapper's guard paths are covered by `scripts/test-media-gen.sh` (no network, no key).
