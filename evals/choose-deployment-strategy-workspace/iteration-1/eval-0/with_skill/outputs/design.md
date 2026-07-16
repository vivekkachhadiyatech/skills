# Deployment Strategy: Admin App (Kubernetes)

## Inputs (from the ask)
- **Cadence:** ~5 deploys/week — routine, frequent.
- **Downtime tolerance:** none (recent 20-min outage is the pain being fixed).
- **Rollback speed:** must be fast.
- **Real-traffic test:** required — validate a bad release on a *slice* of real traffic before full cutover.
- **Infra budget:** not stated → assume normal (headroom for a few extra pods, not a full second prod env).
- **Monitoring:** precondition — must be in place before shifting traffic (see gate below).

## 1. Chosen strategy — **Canary**
The only two inputs that actually discriminate here are "validate a bad release on a slice of real traffic *before* full cutover" and "fast rollback."
- Canary is the one strategy that puts a **subset of real production traffic** on the new version, watches it, then migrates everyone — that is literally the request.
- Rollback = drop the canary (scale it to 0 / shift weight back to 0%), seconds, no rebuild.
- Cost is a few extra pods, not a second prod environment — right-sized for 5x/week routine releases.

Start at **90% v1 / 10% v2**, then step 10 → 50 → 100 if metrics stay green (doc reference split is 80/20; 10% is a tighter first blast radius for an app that just caused an outage).

## 2. Why not the alternatives
| Strategy | Why it loses here |
|---|---|
| **Recreate** | Downtime (that's the outage you're eliminating) + unsafe rollback. Non-critical/dev only. Out. |
| **Rolling** (current default, likely what bit you) | No downtime, but **no real-traffic validation gate** — a bad release rolls to 100% of pods before you know it's bad. That is exactly how 20 min of downtime happened. Rollback is a gradual `undo`, slower than dropping a canary. |
| **Blue-Green** | Instant rollback ✔ but **no partial-traffic test** — you cut 100% over at once, and it costs a full second production-quality environment. Overkill in cost and it doesn't give the "slice of real traffic" requirement. Runner-up on rollback speed only. |
| **A/B** | Optimizes for comparing UX/business metrics per cohort, not for shipping a safe upgrade. Wrong tool. |
| **Shadow** | Mirrors traffic with no user impact, but responses are discarded (needs mock services) — can't validate the real user-facing path, and it's the most complex. |

**Runner-up: Blue-Green** — genuinely instant rollback and no downtime, but it gives you all-or-nothing cutover and no way to bleed 10% of real traffic onto the new version first. The requirement is explicitly a *slice* before full cutover, so Canary wins; Blue-Green would only win if the extra ask were "instant flip of 100%."

## 3. Concrete K8s config

Weighted traffic requires an Ingress/mesh that supports weights (replica-ratio canaries are coarse and drift with autoscaling). Below uses **Argo Rollouts** (purpose-built, gives automated analysis + one-command abort). Plain-Ingress fallback noted after.

### Argo Rollouts (recommended)

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Rollout
metadata:
  name: admin
  namespace: admin
spec:
  replicas: 6
  revisionHistoryLimit: 5          # keeps last 5 for `undo`
  selector:
    matchLabels: { app: admin }
  template:
    metadata:
      labels: { app: admin }
    spec:
      containers:
        - name: admin
          image: registry.internal/admin:__TAG__   # CI substitutes the digest
          ports: [{ containerPort: 8080 }]
          readinessProbe:                 # gates traffic; no probe = the outage risk
            httpGet: { path: /healthz, port: 8080 }
            initialDelaySeconds: 5
            periodSeconds: 5
          livenessProbe:
            httpGet: { path: /livez, port: 8080 }
            periodSeconds: 10
  strategy:
    canary:
      canaryService: admin-canary
      stableService: admin-stable
      trafficRouting:
        nginx:                            # or istio / smi — weighted, not replica-based
          stableIngress: admin
      steps:
        - setWeight: 10
        - pause: { duration: 10m }        # bake window on real traffic
        - analysis:                       # AUTO-ABORT gate (see §5)
            templates: [{ templateName: admin-error-rate }]
        - setWeight: 50
        - pause: { duration: 10m }
        - setWeight: 100
```

```yaml
apiVersion: argoproj.io/v1alpha1
kind: AnalysisTemplate
metadata:
  name: admin-error-rate
  namespace: admin
spec:
  metrics:
    - name: http-5xx-rate
      interval: 1m
      count: 5                            # 5 samples over the pause
      successCondition: result < 0.02     # <2% 5xx on the canary pods
      failureLimit: 1                      # one breach → rollout aborts, shifts to 0%
      provider:
        prometheus:
          address: http://prometheus.monitoring:9090
          query: |
            sum(rate(http_requests_total{app="admin",canary="true",status=~"5.."}[2m]))
            /
            sum(rate(http_requests_total{app="admin",canary="true"}[2m]))
```

Two Services (`admin-stable`, `admin-canary`) both select `app: admin`; Argo manages the pod labels and the NGINX Ingress `canary-weight` annotation so weight is real (10% of requests), not replica-approximate.

### Plain NGINX Ingress fallback (no Argo/mesh)
Two Deployments + two Services + two Ingresses sharing one host; the canary Ingress carries:
```
nginx.ingress.kubernetes.io/canary: "true"
nginx.ingress.kubernetes.io/canary-weight: "10"   # bump 10→50→100 by hand
```
Manual weight edits and manual metric-watching — acceptable, but you lose the auto-abort in §5.

## 4. CI/CD placement
Rollout runs in the **CD stage, downstream of the e2e gate**:
`commit → CI build + unit/integration → deploy to staging → staging e2e → [gate] → CD applies the Rollout to prod`.
The canary steps (`setWeight` + `pause` + `analysis`) all live in that prod-deploy stage. The `analysis` step is fed by **Prometheus/alerting** — canary has no staging safety net, so monitoring is a hard precondition, not optional. Progression 10→50→100 is automatic only while metrics stay green.

## 5. Rollback plan (the mechanism, not the pattern)
- **Automatic:** the `AnalysisTemplate` (5xx > 2% for one interval) trips `failureLimit`, Argo **aborts** the rollout and shifts canary weight back to **0%** — stable v1 is already serving the other 90%, so users see no cutover. This is the fast-rollback guarantee, enforced by the analysis gate, not by an on-call human.
- **Manual, instant:** `kubectl argo rollouts abort admin -n admin` (weight → 0% immediately) or `undo admin` to the prior revision (kept via `revisionHistoryLimit: 5`).
- **Plain-Ingress fallback:** set `canary-weight: "0"` on the canary Ingress — one-line revert, seconds.

**Invariant during canary:** v1 and v2 serve real users *simultaneously* → the release must be **backward/forward-compatible** (DB schema and API contract). Ship expand-then-contract migrations (add columns/endpoints first, remove only after v2 is 100% and stable); a destructive migration breaks the 90% still on v1 and defeats the whole rollback path.
