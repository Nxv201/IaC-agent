---
name: alertmanager-alerting
description: "Alert design and Alertmanager: symptom-based alerts, page vs ticket severity, alert rule structure with runbook_url, routing tree, grouping, inhibition, silences, receivers (Slack, PagerDuty, SNS), amtool checks, and measuring alert noise for tuning. For writing and tuning alerts as code."
version: 0.1.0
category: sre
triggers: ["alert", "alerting", "alertmanager", "amtool", "paging", "pagerduty", "opsgenie", "silence", "inhibit", "alert fatigue", "noisy alert", "prometheusrule"]
used_by: [sre-engineer, incident-commander, k8s-platform-engineer, cloud-ops-engineer]
related_skills: [prometheus-promql, slo-engineering, runbooks-oncall-postmortem, grafana-dashboards]
anti_patterns:
  - "Paging on causes (CPU, memory) instead of user-facing symptoms"
  - "Alerts without runbook_url, owner or severity"
  - "for: 0s on noisy signals, or for: longer than the time users can tolerate"
  - "Silencing a flapping alert forever instead of fixing or deleting it"
  - "Every alert routed to one channel with the same urgency"
  - "Same alert defined in both Prometheus and Grafana alerting"
---

# Alerting and Alertmanager

## Principles

1. **Page only when a human must act now** and the problem is user-visible or will be soon (SLO burn, data loss risk, full disk in < 4 h).
2. **Everything else is a ticket** (fix within business days) or a dashboard, not an alert.
3. **Every alert has**: `severity`, `team`/owner, `summary`, `description`, `runbook_url`. Missing any of these is a finding.
4. **Prefer SLO burn-rate alerts** for services (see `slo-engineering`). Keep cause-based alerts only for things that burn no SLO yet but will (certificates expiring, disk filling, backups failing).
5. **One alert source.** Choose Prometheus rules + Alertmanager *or* Grafana alerting per signal; do not duplicate.

| Severity | Meaning | Route |
|----------|---------|-------|
| `page` | Wake someone up | PagerDuty / Opsgenie (on-call) |
| `ticket` | Needs a fix, not tonight | Ticket queue or team channel |
| `info` | Context only | Dashboard; usually not an alert at all |

## Alert rule

```yaml
- alert: CheckoutHighErrorRate
  expr: service:http_errors:ratio_rate5m{service="checkout"} > 0.05
  for: 5m
  labels:
    severity: page
    team: payments
  annotations:
    summary: "Checkout 5xx above 5% for 5m"
    description: "Error ratio is {{ $value | humanizePercentage }} on {{ $labels.service }}."
    runbook_url: "https://git.example.com/runbooks/checkout/high-error-rate.md"
    dashboard: "https://grafana.example.com/d/checkout"
```

`for:` filters blips. Pick it from how long users tolerate the symptom, usually 2–10 minutes for pages.

## Alertmanager routing

```yaml
route:
  receiver: default-ticket
  group_by: [alertname, cluster, service]
  group_wait: 30s        # wait to batch the first notification
  group_interval: 5m     # wait before sending new alerts in an existing group
  repeat_interval: 4h    # resend if still firing
  routes:
    - matchers: [ severity="page" ]
      receiver: oncall-pager
    - matchers: [ severity="ticket" ]
      receiver: team-slack
      group_by: [team]
inhibit_rules:
  - source_matchers: [ alertname="ClusterDown" ]
    target_matchers: [ severity=~"page|ticket" ]
    equal: [cluster]
receivers:
  - name: oncall-pager
    pagerduty_configs:
      - routing_key_file: /etc/alertmanager/secrets/pagerduty-key   # from a Secret, never inline
  - name: team-slack
    slack_configs:
      - api_url_file: /etc/alertmanager/secrets/slack-webhook
        channel: "#payments-alerts"
  - name: default-ticket
```

On AMP the Alertmanager receiver is SNS; fan out from SNS to chat or paging tools.

## Silences

Silences are an operational action (L2+). The agent writes the command with matchers, a duration and a comment, and puts it in `commands_for_human`:

```bash
amtool silence add alertname=CheckoutHighErrorRate service=checkout \
  --duration=2h --comment="Planned DB failover, CHG-123" --alertmanager.url=<url>
```

## Checks the agent runs (L1)

```bash
amtool check-config alertmanager.yaml
amtool config routes test --config.file=alertmanager.yaml severity=page service=checkout   # which receiver?
amtool config routes show --config.file=alertmanager.yaml
promtool test rules tests/*.test.yaml
```

## Measuring noise (alert tuning input)

```promql
# Firing alerts by name over 30 days (from Prometheus' own ALERTS series)
sort_desc(sum by (alertname) (count_over_time(ALERTS{alertstate="firing"}[30d])))

# Alerts that flap: many short firing periods
changes(ALERTS{alertstate="firing"}[1d])
```

Combine with the paging tool's export: pages per week, pages at night, time to acknowledge, and whether each page led to action. Classify each alert:

| Class | Signal | Action |
|-------|--------|--------|
| Actionable | Led to a fix or mitigation | Keep; check runbook is current |
| Noisy | Fired, no action, resolved by itself | Raise `for:`, change threshold, or move to burn-rate |
| Duplicate | Fires with another alert for the same cause | Inhibit or delete |
| Wrong severity | Paged for a ticket-level problem | Downgrade to `ticket` |
| Dead | Never fired in 90 days and cannot fire | Test it or delete |

Target for a healthy rotation: on average at most about two pages per 12-hour shift, and most pages actionable.

## Review checklist

- [ ] Each alert has severity, team, summary, description, runbook_url
- [ ] Pages are symptom- or SLO-based; cause alerts are tickets unless imminent
- [ ] Route test shows the intended receiver for each severity
- [ ] Secrets read from files/Secrets, not inline in the config
- [ ] Rule unit tests cover firing and non-firing cases
