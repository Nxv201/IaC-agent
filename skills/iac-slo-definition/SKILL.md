---
name: iac-slo-definition
description: "Define SLIs, SLO targets and an error budget policy for one service, then generate burn-rate alerts, SLO dashboard and runbook as code. Proposes; the service owner agrees the targets."
trigger: /iac-slo-definition
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L1
agents_used: [platform-lead, sre-engineer, k8s-platform-engineer, developer-platform-engineer, change-gatekeeper]
skills_used: [slo-engineering, prometheus-promql, alertmanager-alerting, grafana-dashboards, runbooks-oncall-postmortem]
inputs:
  required: [service, owner]
  optional: [user_journeys, dependencies, current_metrics, window_days]
outputs: [slo_document, error_budget_policy, recording_rules, burn_rate_alerts, slo_dashboard, runbook]
---

# SLO Definition Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
UNDERSTAND → CHECK TELEMETRY → PROPOSE SLIs/SLOs → OWNER AGREES → GENERATE AS CODE → TEST → REVIEW → HANDOVER
    1              2                  3                 4                5              6        7          8
```

## Stage 1: UNDERSTAND

**Agent:** sre-engineer

- Who the users are, the 1–3 critical user journeys, request/batch/queue type, dependencies and their SLOs, traffic shape.

**Gate:** journeys and service type written down.

## Stage 2: CHECK TELEMETRY

**Agent:** sre-engineer with k8s-platform-engineer

- Do the metrics needed for good/valid events exist (request counter with status code, latency histogram with a bucket at the threshold)? Are targets scraped (`up == 1`)? Is there 2–4 weeks of history?
- Missing telemetry becomes a ticket to the service team (or developer-platform-engineer for template-wide fixes).

**Gate:** each proposed SLI has a working query, or the gap is a ticket and the workflow pauses.

## Stage 3: PROPOSE

**Agent:** sre-engineer

- SLI definitions, targets based on the last 28 days of actual performance and dependency SLOs, window (default 28 or 30 days), exclusions.
- Error budget policy from the `slo-engineering` table.

**Gate:** targets are achievable on history (would not have been breached every month) and below dependency limits.

## Stage 4: OWNER AGREES

**Human:** the service owner accepts targets and policy. The workflow stops here until they do.

## Stage 5: GENERATE AS CODE

**Agent:** sre-engineer

- Sloth/Pyrra spec or hand-written recording rules; multi-window burn-rate alerts (page 14.4/6, ticket 1) with `runbook_url`.
- SLO dashboard row (Grafana JSON) and runbook `runbooks/<service>/slo-burn.md`.
- SLO document committed next to the service.

## Stage 6: TEST

**Agent:** sre-engineer

- `promtool check rules`, `promtool test rules` with a fast-burn and a slow-burn case, `amtool config routes test` for the page and ticket labels.

**Gate:** all checks pass.

## Stage 7: REVIEW

**Agent:** change-gatekeeper

## Stage 8: HANDOVER

**Agent:** platform-lead: PR link, SLO summary table, `commands_for_human` (merge/sync), when to review the SLO next (quarterly).

## State snapshot

```yaml
workflow_state:
  workflow: slo-definition
  service: <name>
  slis: []
  owner_agreed: false
  checks_passed: false
  current_stage: <1-8>
```
