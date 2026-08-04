# Skill Backlog

Tracking list of skills to add to this repo. Grouped by SDLC phase.

Status: `[ ]` idea · `[~]` in progress · `[x]` shipped

**Build-first shortlist** (daily use, low build cost): commit-msg, pr-review, secret-scan, migration-safety, stacktrace, readme-gen, spec-writer, test-plan, ci-pipeline, postmortem.

---

## Requirements / planning
- [ ] spec-writer — idea → structured spec (stories, acceptance criteria)
- [ ] estimate — feature → tasks + effort/risk
- [ ] user-story-split — epic → shippable slices
- [ ] ambiguity-hunt — flag vague/missing/contradictory requirements
- [ ] refactor-plan — big refactor → safe tiny commits (RFC)

## Design / architecture
- [x] System Design Skills — 24 skills (already in repo)
- [ ] tradeoff-matrix — compare approaches on cost/complexity/risk
- [ ] threat-model — STRIDE pass, list attack surface
- [ ] capacity-plan — estimate load/storage/cost from traffic
- [ ] contract-first — draft API/event schema, lock interface before impl
- [ ] adr — record architecture decision (context/decision/consequences)

## Implementation
- [ ] tdd-loop — red-green-refactor driver
- [ ] add-endpoint — spec → route + handler + test + validation
- [ ] new-service — scaffold service (layout, config, Dockerfile, CI)
- [ ] feature-flag — add, gate, cleanup a flag
- [ ] error-handling-pass — audit swallowed errors, missing timeouts/retries
- [ ] i18n-extract — hardcoded strings → locale files
- [ ] explain-this — function/file → plain-English walkthrough + data flow
- [ ] regex-build — intent → tested regex + explanation
- [ ] cron-explain — parse/build cron expressions

## Database / API
- [ ] migration-gen — schema change → migration (up/down) for the ORM
- [ ] migration-safety — check migration is backward-compat / zero-downtime
- [ ] sql-tune — slow query → index/rewrite
- [ ] db-schema-review — flag missing indexes, bad types, N+1
- [ ] api-mock — mock server from OpenAPI/schema

## Code review
- [ ] pr-review — diff review, severity-tagged findings
- [ ] pr-description — diff → PR body (what/why/test plan)
- [ ] review-checklist — repo-specific pre-merge checklist
- [ ] breaking-change-detect — flag API/schema breaks vs main

## Testing / QA
- [ ] test-plan — test matrix (unit/integration/e2e/edge)
- [ ] test-gap / coverage-gap — untested critical paths + suggested cases
- [ ] flaky-test-hunt — find + diagnose non-deterministic tests
- [ ] load-test-gen — k6/Locust script from endpoint spec
- [ ] fixture-gen — realistic test data/factories
- [ ] repro-bug — bug report → minimal repro + failing test

## Debugging
- [ ] stacktrace — parse trace → root cause file:line + fix
- [ ] log-triage — cluster errors, rank by impact
- [ ] git-bisect-helper — drive bisect to breaking commit
- [ ] perf-profile — profiler output → ranked hotspots

## Build / CI-CD
- [ ] ci-pipeline — scaffold CI (lint/test/build/deploy)
- [ ] build-break-triage — parse CI failure → cause
- [ ] pipeline-speedup — slow CI steps → cache/parallel
- [ ] dockerize — Dockerfile + compose for existing project
- [ ] env-doctor — missing env vars, wrong versions, broken tooling

## Deploy / release
- [ ] rollout-plan — pick + script deploy strategy (canary/blue-green/rolling)
- [ ] rollback-runbook — rollback steps for a release
- [ ] preflight — pre-deploy checklist (env, secrets, health, flags)
- [ ] release-notes / changelog — build from merged PRs/commits since last tag

## Operate / monitor
- [ ] runbook — incident → reusable runbook
- [ ] alert-tune — cut alert noise, fix thresholds
- [ ] slo-define — SLI/SLO/error budget for a service
- [ ] oncall-summary — digest incidents/alerts for handoff

## Incident / support
- [ ] incident-timeline — logs/alerts → outage timeline
- [ ] postmortem — blameless postmortem (impact, root cause, actions)
- [ ] hotfix-flow — urgent fix → test → cherry-pick → deploy

## Git / workflow
- [ ] commit-msg — Conventional Commit from staged diff
- [ ] conflict-resolver — walk through merge/rebase conflicts
- [ ] branch-cleanup — list merged/stale branches, safe-delete

## Security
- [ ] secret-scan — grep repo for committed secrets before push
- [ ] dep-audit — deps → known CVEs + upgrade suggestions
- [ ] auth-review — audit auth/session/permission code

## Docs / knowledge
- [ ] readme-gen — build/refresh README from code + structure
- [ ] onboarding — "how this repo works" doc for new devs
- [ ] legacy-map — unknown codebase → module graph + entry points

## Maintenance / evolution
- [ ] dep-upgrade — plan + execute safe dependency bumps
- [ ] tech-debt-ledger — harvest TODO/FIXME/debt → tracked list
- [ ] deprecation-plan — stage removal with migration path
- [ ] dead-code-hunt — unused exports/imports/deps
