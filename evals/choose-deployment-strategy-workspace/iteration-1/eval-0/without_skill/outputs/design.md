# Admin App Deployment Strategy: Canary

## Context

- Admin app on Kubernetes, deployed ~5x/week (high change frequency).
- A recent bad release caused **20 min of downtime** — the pain is *blast radius* and *rollback speed*, not deploy volume.
- Two hard requirements:
  1. **Fast rollback** when a release is bad.
  2. **Validate a bad release on a slice of real traffic before full cutover** — catch it with production traffic hitting a small % of users, not all of them.

## Decision: Canary

Route a small slice of real production traffic (e.g. 5% → 25% → 50% → 100%) to the new version. Watch its metrics against the stable version. If it's bad, it only ever hit 5% of users, and rollback is "stop shifting, drop the canary" — seconds, not a redeploy.

Canary is the **only** mainstream strategy that satisfies requirement #2 directly: a bad release is exposed to a bounded fraction of real users before you commit.

## Why not the alternatives

| Strategy | Validates on real-traffic slice first? | Rollback speed | Verdict |
|---|---|---|---|
| **Recreate** | No — kill old, start new | Redeploy old (slow) + full downtime | This is basically what you have. Caused the 20 min outage. Reject. |
| **Rolling update** (k8s default) | No — new pods take *all* their share of traffic immediately; no % gate, no comparison | Roll back Deployment, wait for pods to churn (minutes) | Better than recreate but a bad release hits everyone proportionally as it rolls. No validation gate. |
| **Blue-green** | No — you flip 0% → 100% at cutover. Great rollback (flip back instantly) but you learn it's bad *after* every user is on it | Instant (flip service back) | Best-in-class rollback, but fails requirement #2. No partial-traffic validation. |
| **Canary** | **Yes** — 5% of real traffic, compare, then decide | Fast — stop the rollout / route 100% back to stable; canary pods never held the majority | **Chosen.** Meets both requirements. |
| **A/B testing** | Yes, but it's a *product/feature* experiment (route by user attribute for conversion), not a *release-safety* gate | N/A | Wrong tool — measures business metrics, not release health. |

**Canary vs blue-green** is the real fork. Blue-green wins on rollback but is blind until 100% cutover — exactly how you'd repeat the 20-min outage (just with a fast recovery *after* everyone's already broken). Canary trades a slightly slower full rollout for catching the bad release at 5% blast radius. Given the stated requirement to validate before cutover, canary wins. You can even keep the stable version fully running during the canary (blue-green's instant-fallback benefit) — the two aren't mutually exclusive.

## Concrete Kubernetes config

Two paths. Pick based on what's already in the cluster.

### Option A — Argo Rollouts (recommended, automated + metric-gated)

Replaces the `Deployment` with a `Rollout`. Handles traffic stepping and **auto-aborts** on bad metrics, which is the whole point given a 5x/week cadence — you don't want a human babysitting each step.

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Rollout
metadata:
  name: admin
spec:
  replicas: 5
  selector:
    matchLabels: { app: admin }
  template:
    metadata:
      labels: { app: admin }
    spec:
      containers:
        - name: admin
          image: registry/admin:__TAG__   # CI sets this per release
          readinessProbe:                  # gates traffic; no probe = no safety
            httpGet: { path: /healthz, port: 8080 }
  strategy:
    canary:
      canaryService: admin-canary
      stableService: admin-stable
      trafficRouting:
        nginx:                             # or istio / smi / alb — match your mesh/ingress
          stableIngress: admin
      steps:
        - setWeight: 5
        - pause: { duration: 5m }          # bake at 5% while analysis runs
        - setWeight: 25
        - pause: { duration: 5m }
        - setWeight: 50
        - pause: { duration: 5m }
        - setWeight: 100
      analysis:                            # auto-rollback trigger
        templates: [{ templateName: error-rate }]
        startingStep: 1
---
apiVersion: argoproj.io/v1alpha1
kind: AnalysisTemplate
metadata:
  name: error-rate
spec:
  metrics:
    - name: http-5xx-rate
      interval: 1m
      failureLimit: 2                      # 2 bad readings => abort + shift 100% back to stable
      provider:
        prometheus:
          address: http://prometheus.monitoring:9090
          query: |
            sum(rate(http_requests_total{app="admin",status=~"5.."}[2m]))
            / sum(rate(http_requests_total{app="admin"}[2m]))
      # abort when 5xx ratio exceeds 1%
      failureCondition: result > 0.01
```

- **Fast rollback:** `kubectl argo rollouts abort admin` (or automatic via the analysis above) instantly shifts 100% of traffic back to `admin-stable`. The stable ReplicaSet was never scaled down, so recovery is a routing change, not a pod restart. `kubectl argo rollouts undo admin` reverts the spec.
- **Validate on a slice:** the `setWeight: 5` + `pause` + `analysis` block *is* the "bad release on real traffic before full cutover" requirement, enforced automatically.

### Option B — Plain Deployments, no new controller (if Argo/Flagger isn't wanted)

Two Deployments behind one Service; shift traffic by replica ratio. Cruder (weight granularity = 1/total-pods, no auto-analysis) but zero new dependencies.

```yaml
# stable: 9 replicas, canary: 1 replica  => ~10% canary traffic via the shared selector
apiVersion: apps/v1
kind: Deployment
metadata: { name: admin-stable }
spec:
  replicas: 9
  selector: { matchLabels: { app: admin, track: stable } }
  template:
    metadata: { labels: { app: admin, track: stable } }
    spec: { containers: [ { name: admin, image: registry/admin:v-stable } ] }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: admin-canary }
spec:
  replicas: 1
  selector: { matchLabels: { app: admin, track: canary } }
  template:
    metadata: { labels: { app: admin, track: canary } }
    spec: { containers: [ { name: admin, image: registry/admin:v-new } ] }
---
apiVersion: v1
kind: Service
metadata: { name: admin }
spec:
  selector: { app: admin }        # matches BOTH tracks -> ~10% hits canary
  ports: [ { port: 80, targetPort: 8080 } ]
```

- **Promote:** `kubectl scale deploy/admin-canary --replicas=9 && kubectl scale deploy/admin-stable --replicas=1`, then bump stable's image and drop canary to 0.
- **Rollback:** `kubectl scale deploy/admin-canary --replicas=0` — bad version off in seconds, stable untouched.
- **Limits (ponytail: known ceiling):** weighting is coarse (pod-count granularity) and there's no automatic metric gate — you watch a dashboard. Fine to start; move to Option A when 5x/week makes manual watching the bottleneck.

## Recommendation

Go **Option A (Argo Rollouts)**. At 5 deploys/week, the automated 5% bake + metric-triggered auto-abort is what actually prevents the next 20-min outage without a human gating every step. Keep the stable ReplicaSet hot during canary so rollback is a routing flip, not a redeploy.
