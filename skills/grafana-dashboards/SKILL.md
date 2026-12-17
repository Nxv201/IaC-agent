---
name: grafana-dashboards
description: "Grafana dashboards as code: provisioning via ConfigMap sidecar, grafana-operator or the Terraform grafana provider, Amazon Managed Grafana, folder and datasource conventions, RED/USE/SLO dashboard layouts, template variables, panel rules, and reviewing dashboard JSON. For building and reviewing dashboards."
version: 0.1.0
category: sre
triggers: ["grafana", "dashboard", "panel", "amazon managed grafana", "amg", "grafana-operator", "dashboard json", "grafonnet", "red method", "use method"]
used_by: [sre-engineer, k8s-platform-engineer, incident-commander, developer-platform-engineer, mlops-engineer]
related_skills: [prometheus-promql, slo-engineering, alertmanager-alerting, observability]
anti_patterns:
  - "Dashboards built by hand in the UI with no copy in Git"
  - "Hard-coded datasource UIDs, cluster names or namespaces instead of variables"
  - "Walls of 40 panels with no question each one answers"
  - "Percentile panels averaged across instances"
  - "Admin API keys committed to the repo"
---

# Grafana Dashboards

## Where Grafana runs

| Option | Notes |
|--------|-------|
| Grafana from kube-prometheus-stack | Dashboards loaded from ConfigMaps by the sidecar (label `grafana_dashboard: "1"`) |
| grafana-operator | `GrafanaDashboard` / `GrafanaFolder` / `GrafanaDatasource` CRDs, managed by GitOps |
| Amazon Managed Grafana (AMG) | IAM Identity Center sign-in; manage dashboards with the Terraform `grafana` provider using a service account token from Secrets Manager |

All three keep the dashboard JSON in Git. The UI is for drafting; export the JSON and commit it.

## Repository layout

```text
observability/
  dashboards/
    platform/        k8s-cluster.json, node-usage.json
    services/        checkout.json, orders.json
    slo/             slo-overview.json
  datasources/       prometheus.yaml, cloudwatch.yaml
```

One folder per team or domain. Dashboard `uid` is stable and set by you (e.g. `svc-checkout`), so links in runbooks and alerts never break.

## Provisioning examples

```yaml
# kube-prometheus-stack sidecar
apiVersion: v1
kind: ConfigMap
metadata:
  name: dashboard-checkout
  namespace: monitoring
  labels: { grafana_dashboard: "1" }
  annotations: { grafana_folder: "Services" }
data:
  checkout.json: |-
    { ...exported dashboard JSON... }
```

```hcl
# Terraform grafana provider (AMG or self-hosted)
resource "grafana_folder" "services" { title = "Services" }

resource "grafana_dashboard" "checkout" {
  folder      = grafana_folder.services.id
  config_json = file("${path.module}/dashboards/services/checkout.json")
}
```

## Layouts that work

**Service (RED)**: top row answers "are users OK?"

| Row | Panels |
|-----|--------|
| SLO | Availability and latency SLI vs target, error budget remaining |
| RED | Request rate, error ratio, p50/p90/p99 latency (from histogram buckets) |
| Saturation | CPU / memory vs requests and limits, pod count vs HPA max, queue depth |
| Dependencies | Upstream error rate and latency (DB, cache, external APIs) |
| Changes | Annotations for deploys (Argo CD sync) and incidents |

**Infrastructure (USE)**: Utilisation, Saturation, Errors per resource (node, disk, network, database).

**SLO overview**: one row per service: SLI, target, budget remaining, current burn rate.

## Variables

Use template variables instead of hard-coded values: `datasource` (type prometheus), `cluster`, `namespace`, `service`. Chain them:

```text
label_values(up, cluster)
label_values(kube_pod_info{cluster="$cluster"}, namespace)
```

Reference the datasource as `${datasource}` in every panel so the dashboard works across environments.

## Panel rules

- Every panel title is a question or a quantity with a unit ("p99 latency (s)", "5xx ratio").
- Set units (seconds, bytes, percent 0.0–1.0) and sensible thresholds that match the alert thresholds.
- Use recording rules (see `prometheus-promql`) for heavy queries.
- Link each panel or row to its runbook; link alerts to the dashboard `uid`.
- Keep to about 6–12 panels in the first screen; push detail to linked drill-down dashboards.

## Review (L1)

Agents review dashboard JSON as files: check `uid` set, `${datasource}` used, no hard-coded namespaces, units set, panel queries valid (`promtool` can check the recording rules they rely on). Uploading or changing a live dashboard is a change for humans or the GitOps controller.

```bash
jq -r '.uid, .title' dashboards/services/checkout.json
jq -r '.. | .datasource? // empty | tostring' dashboards/services/checkout.json | sort -u   # find hard-coded datasources
```

## Checklist

- [ ] JSON in Git, stable `uid`, correct folder
- [ ] Datasource and environment are variables
- [ ] Top row answers "are users OK?" (SLO / RED)
- [ ] Units and thresholds set; thresholds match alerts
- [ ] Deploy annotations present
- [ ] No tokens or API keys in the repo
