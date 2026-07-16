---
name: choose-deployment-strategy
description: 'Use when a user is choosing a deployment / release strategy and needs a decision — not just a concept explained. Triggers on: "canary or blue-green?", "how should we roll this out", picking blue-green / canary / rolling / recreate / A-B, matching it to a Kubernetes rollout or CI/CD stage, or trading off downtime vs rollback speed vs cost. Fires even for one choice (e.g. "rolling or recreate for this service?"). Do NOT use for explaining a deployment concept in the abstract (use devops-cicd), writing the pipeline YAML, or fixing a broken deploy.'
---
# Choose a Deployment Strategy

## When to use / when not to
- **Use** when you must pick HOW a service upgrade reaches production and want the trade-off (downtime, rollback speed, infra cost, real-traffic testing) reasoned out, plus the matching Kubernetes rollout and CI/CD stage.
- **Not** for pure concept recall — read `../knowledge/devops-cicd.md` §7 directly. Not for wiring the pipeline itself (that's §8), writing the Deployment YAML, or picking a Service type (§3).

## Inputs to gather first
1. **Downtime tolerance** — can users see a blip, or must availability stay 100%?
2. **Rollback speed needed** — instant one-switch revert, or is "roll forward / redeploy" acceptable?
3. **Infra cost budget** — can you run two full production-quality environments, or only headroom for a few extra pods?
4. **Need to test on real traffic** — validate on real users/requests before full cutover, compare business/UX metrics, or neither?
5. **Criticality** — non-critical/dev workload vs high-stakes release. Recreate/Big-Bang is only acceptable for the former.
6. **Monitoring maturity** — canary and A/B make production the test bed, so solid metrics/alerting (§10) are a precondition.

## Decision procedure
Walk the options. Stop at the first that fits your inputs. All properties, mechanisms, and traffic splits are from `../knowledge/devops-cicd.md` §7 (deployment-strategies) unless noted.

**Option A — Recreate / Big-Bang / Multi-Service**
- Mechanism: terminate ALL old instances, then create all new ones (Big-Bang deploys new versions to every service at once).
- Downtime: **yes.** Cost: lowest. Rollback: hard/unsafe. Risk: highest blast radius.
- Pick only when: downtime is acceptable AND workload is non-critical or early development.
- K8s: `strategy.type: Recreate` on the Deployment.

**Option B — Rolling Update**
- Mechanism: replace instances one by one; the load balancer keeps routing to healthy instances, so availability holds. Mixed versions run live simultaneously.
- Downtime: none. Cost: low (no duplicate env). Rollback: slower (roll the update back gradually). Risk: moderate.
- Pick when: steady, low-risk **periodic releases** and you can tolerate mixed versions briefly.
- K8s: default `strategy.type: RollingUpdate` (tune `maxSurge` / `maxUnavailable`).

**Option C — Blue-Green**
- Mechanism: two identical environments — **blue** (current prod) and **green** (staging, one version ahead). Test in green, then switch **100%** of traffic; green becomes prod.
- Downtime: none. Cost: **high** (two production-quality environments). Rollback: **instant** — switch traffic back to blue. Risk: low.
- Pick when: high-stakes update needing clean instant rollback AND you can afford double infra.
- K8s: two Deployments (blue/green); flip the Service selector, or use two Ingress backends, to cut traffic over.

**Option D — Canary**
- Mechanism: release the new version to a subset first (doc split: **80% V1 / 20% V2**), monitor, then gradually migrate everyone.
- Downtime: none. Cost: cheaper than blue-green (a few extra pods, no full second env). Rollback: easy (drop the canary). Risk: limited blast radius, but **no staging → you test in production**.
- Pick when: you must limit blast radius and validate on real users cheaply, and monitoring is solid.
- K8s: two Deployments behind one Service with replica counts at the split ratio (e.g. 4:1 for 80/20), or a service mesh / Ingress for weighted routing.

**Option E — A/B Testing**
- Mechanism: run different versions concurrently in prod, each an "experiment" for a subset of users (doc split: **V1 = 50%, V2 = 25%**). Control rollout so features don't ship by accident.
- Downtime: n/a. Cost: cheap. Rollback: per-experiment. Risk: low technically, but requires disciplined feature control.
- Pick when: comparing UX/business metrics between versions, not just shipping a safe upgrade.
- K8s: weighted/rule-based routing (Ingress or mesh) by user cohort; often pairs with **Feature Toggle** to decouple deploy from release.

**Also in the doc (know they exist):** **Shadow** — mirror live traffic to the new version without affecting users; most complex, needs mock services; use to validate performance in a real environment. **Feature Toggle** — gate features behind flags for dark launches and an instant kill-switch without redeploy.

### Decision table
| If you need… | Pick | Downtime | Rollback | Infra cost | Real-traffic test |
|---|---|---|---|---|---|
| Simplest, non-critical/dev only | Recreate | yes | hard | lowest | no |
| Steady periodic releases, no downtime | Rolling | none | slow | low | no (mixed versions) |
| Instant clean rollback, high-stakes | Blue-Green | none | instant | high (2 envs) | in green staging |
| Limit blast radius, cheap real-user validation | Canary (80/20) | none | easy | low+ | yes, in prod |
| Compare UX/business metrics | A/B (50/25) | n/a | per-experiment | cheap | yes, in prod |
| Validate perf with zero user risk | Shadow | none | n/a | high (mirror+mocks) | yes, mirrored |
| Decouple deploy from release | Feature Toggle | — | flag flip | low | optional |

### Where it happens in the CI/CD pipeline (§8)
The rollout is the **CD** stage: commit → CI build + unit/integration tests → deploy to staging → staging tests → **CD deploys the approved change to production using the chosen strategy**. Gate production behind automated e2e tests plus (for Continuous Delivery) an approval step. Blue-green's "test in green" and canary/A/B's traffic shift all live in this production-deploy stage, downstream of the e2e gate; canary/A/B additionally depend on **Logging & Monitoring** (§8 CD arc, §10) to decide whether to proceed or roll back.

## Checklist
- [ ] Named downtime tolerance, rollback-speed need, infra budget, and real-traffic need before choosing.
- [ ] Confirmed workload criticality — Recreate/Big-Bang only for non-critical or dev.
- [ ] Chosen strategy maps to a concrete K8s `strategy.type` or Service/Ingress routing.
- [ ] For canary/A/B/shadow: monitoring & alerting (§10) in place BEFORE shifting/mirroring traffic.
- [ ] Rollout sits behind the e2e gate in the CD stage (§8); rollback path is defined.
- [ ] For blue-green: budgeted the second production-quality environment.

## Common pitfalls
- **Canary/A/B with weak monitoring** — no staging means production IS your test bed; without solid metrics you can't tell a bad rollout from noise (§7 core pitfall).
- **Recreate for a critical service** — accepting downtime and unsafe rollback where users notice.
- **Blue-green cost surprise** — two production-quality environments is real spend; don't pick it for routine low-stakes releases where Rolling suffices.
- **Ignoring mixed-version behavior** in Rolling/Canary — old and new run simultaneously; APIs and schemas must be forward/backward compatible.
- **Shipping A/B features by accident** — without rollout control, experiments leak to all users.
- **No CI/CD gate** — manual deploys are a cloud-native anti-pattern (§14); strategy choice is moot if the pipeline can't enforce it.

## Deeper reference
- `../knowledge/devops-cicd.md` **§7 Deployment strategies** — the service-level + K8s-level comparison table, mechanisms, trade-offs, traffic splits (canary 80/20, A/B 50/25), and decision cues this skill is built on.
- `../knowledge/devops-cicd.md` **§8 CI/CD pipelines** — where the rollout runs (CD stage, e2e gate, approval, Logging & Monitoring feedback).
- `../knowledge/devops-cicd.md` **§10 Observability** — the metrics/alerting canary and A/B depend on.
- Also relevant: **§3 Kubernetes service types** (Service/Ingress for traffic routing), **§14 anti-patterns** (missing CI/CD).

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output
Deliver:
1. **Chosen strategy** + one-line why, traced to the inputs (downtime / rollback / cost / real-traffic).
2. **K8s mapping** — the `strategy.type` or Service/Ingress routing (with split ratio if canary/A/B).
3. **CI/CD placement** — which pipeline stage the rollout runs in and its e2e/monitoring gate.
4. **Rollback plan** — the concrete revert action for the chosen strategy.
5. Runner-up considered and why it lost, if the call was close.
