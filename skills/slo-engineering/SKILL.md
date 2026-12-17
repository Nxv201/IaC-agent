---
name: slo-engineering
description: "SLO engineering in practice: choosing SLIs per service type, SLO document template, error budget and error budget policy, multi-window multi-burn-rate alerts in Prometheus, generating rules with Sloth or Pyrra, CloudWatch Application Signals SLOs, and error budget reporting. For defining and implementing SLOs as code."
version: 0.1.0
category: sre
triggers: ["slo", "sli", "error budget", "burn rate", "sloth", "pyrra", "availability target", "reliability target", "slo document", "application signals"]
used_by: [sre-engineer, incident-commander, developer-platform-engineer, mlops-engineer]
related_skills: [prometheus-promql, alertmanager-alerting, grafana-dashboards, observability]
anti_patterns:
  - "SLO of 100% or more nines than dependencies can give"
  - "SLIs measured on CPU or uptime of a host instead of user requests"
  - "An SLO nobody acts on: no error budget policy"
  - "Single-threshold alerts on the SLI instead of burn rate"
  - "Changing the SLO target every time it is missed"
---

# SLO Engineering

## Pick SLIs by service type

| Service type | SLI | Good event |
|--------------|-----|------------|
| Request/response API | Availability | Response not 5xx (and not a timeout) |
| Request/response API | Latency | Response faster than threshold (e.g. 300 ms) |
| Data pipeline / batch | Freshness | Data updated within N minutes |
| Data pipeline / batch | Correctness | Records processed without error |
| Queue consumer | Processing latency | Message handled within N seconds of enqueue |
| Model inference | Availability + latency | As for APIs, plus timeouts on GPU saturation |

SLI = good events / valid events. Measure as close to the user as practical (load balancer or ingress before the app's own metrics).

## SLO document (one per service, in Git)

```markdown
# SLO: checkout
Owner: payments team · Reviewed: <date> · Window: 28 days rolling
| SLI | Definition | Target | Budget (28d) |
| Availability | non-5xx / all requests at ingress | 99.9% | 40m 19s of full outage, or 0.1% of requests |
| Latency | requests < 300 ms / all requests | 99% | 1% of requests |
Exclusions: health checks, requests from synthetic tests.
Error budget policy: see below.
Dependencies and their SLOs: payments-gateway 99.95%, RDS Multi-AZ.
```

Downtime per window: 99% ≈ 6h43m, 99.5% ≈ 3h22m, 99.9% ≈ 40m, 99.95% ≈ 20m, 99.99% ≈ 4m (28 days).

## Error budget policy (agree with the service owner)

| Budget remaining | Action |
|------------------|--------|
| > 50% | Ship normally |
| 25–50% | Risky changes need an extra reviewer; prioritise top reliability tickets |
| < 25% | Only reliability fixes and low-risk changes |
| Exhausted | Feature freeze for the service until budget recovers or the owner signs off; postmortem required |

## Multi-window, multi-burn-rate alerts

Burn rate = observed error ratio / allowed error ratio (1 − SLO). For a 30-day window:

| Severity | Long window | Short window | Burn rate | Budget used when it fires |
|----------|-------------|--------------|-----------|---------------------------|
| page | 1h | 5m | 14.4 | 2% |
| page | 6h | 30m | 6 | 5% |
| ticket | 3d | 6h | 1 | 10% |

Both windows must exceed the rate: the long window proves it is significant, the short window proves it is still happening (fast reset).

```yaml
# Recording rules for each window (repeat for 5m, 30m, 1h, 6h, 3d)
- record: slo:sli_error:ratio_rate1h
  expr: |
    sum by (service) (rate(http_requests_total{code=~"5.."}[1h]))
    / sum by (service) (rate(http_requests_total[1h]))
# Page alert, SLO 99.9% (error budget 0.001)
- alert: CheckoutErrorBudgetBurnFast
  expr: |
    (slo:sli_error:ratio_rate1h{service="checkout"} > (14.4 * 0.001)
     and slo:sli_error:ratio_rate5m{service="checkout"} > (14.4 * 0.001))
    or
    (slo:sli_error:ratio_rate6h{service="checkout"} > (6 * 0.001)
     and slo:sli_error:ratio_rate30m{service="checkout"} > (6 * 0.001))
  labels: { severity: page, team: payments }
  annotations:
    summary: "checkout is burning its 30d error budget fast"
    runbook_url: "https://git.example.com/runbooks/checkout/slo-burn.md"
```

## Generate instead of hand-writing

Sloth (`sloth generate -i slos/checkout.yaml -o rules/checkout-slo.yaml`) or Pyrra (`ServiceLevelObjective` CRD) produce the recording rules, burn-rate alerts and dashboards from a short spec. Prefer one generator per organisation; commit both the spec and the generated rules, and review the diff.

```yaml
# Sloth spec
version: prometheus/v1
service: checkout
slos:
  - name: requests-availability
    objective: 99.9
    sli:
      events:
        error_query: sum(rate(http_requests_total{service="checkout",code=~"5.."}[{{.window}}]))
        total_query: sum(rate(http_requests_total{service="checkout"}[{{.window}}]))
    alerting:
      name: CheckoutAvailability
      labels: { team: payments }
      page_alert: { labels: { severity: page } }
      ticket_alert: { labels: { severity: ticket } }
```

On CloudWatch, Application Signals supports SLOs with burn-rate alarms; express them in IaC like any other alarm.

## Error budget report

```promql
# Budget remaining over 28d (1 = untouched, 0 = exhausted, negative = overspent)
1 - (
  (1 - (sum(increase(http_requests_total{service="checkout",code!~"5.."}[28d]))
        / sum(increase(http_requests_total{service="checkout"}[28d]))))
  / (1 - 0.999)
)
```

Report per service: target, actual SLI, budget remaining, top incidents that spent budget, policy state.

## Checklist

- [ ] SLIs measure user requests, with a written definition and exclusions
- [ ] Target is below what dependencies allow, agreed with the owner
- [ ] Error budget policy written and agreed
- [ ] Burn-rate alerts (page + ticket) generated and unit-tested
- [ ] SLO dashboard row and monthly report exist
