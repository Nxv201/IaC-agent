---
name: observability
description: "Observability on AWS, tool-neutral: metrics, logs and traces; SLI queries and multi-window burn-rate alerts in both CloudWatch and Prometheus forms; Amazon Managed Prometheus / Grafana; dashboards and runbooks as code; log retention and cost. For SRE work and incident investigation."
version: 0.1.0
category: aws
triggers: ["cloudwatch", "prometheus", "grafana", "alert", "alarm", "slo", "sli", "burn rate", "dashboard", "logs insights", "opentelemetry", "x-ray"]
used_by: [sre-engineer, incident-commander, k8s-platform-engineer, cicd-engineer, mlops-engineer, cloud-ops-engineer, developer-platform-engineer]
related_skills: [eks-gitops, aws-cost-optimization, prometheus-promql, alertmanager-alerting, grafana-dashboards, slo-engineering]
anti_patterns:
  - "Alerting on CPU instead of user-facing symptoms"
  - "Pages without runbooks"
  - "Log groups with infinite retention"
  - "High-cardinality labels (user IDs, request IDs) on metrics"
  - "Dashboards and alarms created by hand in the console"
---

# Observability

This skill is the tool-neutral overview. For depth on the Prometheus stack read `prometheus-promql`, `alertmanager-alerting`, `grafana-dashboards` and `slo-engineering`.

## Three signals

| Signal | Answers | AWS-native | Open source / managed |
|--------|---------|------------|-----------------------|
| Metrics | Is it healthy? how much? | CloudWatch metrics | Prometheus, Amazon Managed Service for Prometheus |
| Logs | What happened exactly? | CloudWatch Logs + Logs Insights | Loki, OpenSearch |
| Traces | Where is the time spent across services? | AWS X-Ray | OpenTelemetry → Tempo / Jaeger / X-Ray |

Instrument with **OpenTelemetry** so the backend can change later. No stack is chosen yet; give both CloudWatch and Prometheus forms.

## SLI examples

Availability (request based): good = non-5xx responses, total = all responses.

**Prometheus**

```promql
sum(rate(http_requests_total{job="orders-api",code!~"5.."}[5m]))
/
sum(rate(http_requests_total{job="orders-api"}[5m]))
```

**CloudWatch (ALB metrics, metric math)**

```text
e1 = 1 - (HTTPCode_Target_5XX_Count / RequestCount)
```

## Multi-window burn-rate alert (SLO 99.9 %, 30 days)

Error budget = 0.1 %. Page when burn rate ≥ 14.4 over 1 h **and** 5 m; ticket when ≥ 1 over 3 d **and** 6 h (shorter windows confirm the problem is still happening).

```yaml
# PrometheusRule (excerpt)
- alert: OrdersApiErrorBudgetBurnFast
  expr: |
    (sum(rate(http_requests_total{job="orders-api",code=~"5.."}[1h])) / sum(rate(http_requests_total{job="orders-api"}[1h]))) > (14.4 * 0.001)
    and
    (sum(rate(http_requests_total{job="orders-api",code=~"5.."}[5m])) / sum(rate(http_requests_total{job="orders-api"}[5m]))) > (14.4 * 0.001)
  labels: { severity: page }
  annotations: { runbook_url: "https://.../runbooks/orders-api-errors" }
```

CloudWatch equivalent: two metric-math alarms (1 h and 5 m periods) on the error ratio, combined with a **composite alarm** (`ALARM(a) AND ALARM(b)`).

## Logs

- Structured JSON logs with `trace_id`, `service`, `env`, `level`.
- Retention set on every log group (e.g. 30 days app, 1 year audit to S3).
- Logs Insights for investigation:

```text
fields @timestamp, status, path, latency_ms
| filter status >= 500
| stats count() by bin(1m), path
```

## As code

Alarms, composite alarms, dashboards (CloudWatch dashboard JSON or Grafana JSON), PrometheusRules, Grafana provisioning — all in Git, reviewed, deployed by IaC / GitOps.

## Runbook template

```markdown
# <Alert name>
What it means · User impact · First checks (dashboards, logs query) ·
Likely causes · Mitigations (most reversible first) · Escalation
```

## Cost notes

CloudWatch charges for custom metrics, alarms, log ingestion and storage, and Logs Insights scans. Avoid high-cardinality dimensions; set retention; sample debug logs.
