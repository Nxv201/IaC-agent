---
name: iac-alert-tuning
description: "Periodic review of alert noise: collect firing history and paging data, classify each alert (actionable, noisy, duplicate, wrong severity, dead), propose rule and routing changes as code, and check runbook coverage. Never silences or deletes alerts directly."
trigger: /iac-alert-tuning
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L1
agents_used: [platform-lead, sre-engineer, incident-commander, change-gatekeeper]
skills_used: [alertmanager-alerting, prometheus-promql, slo-engineering, runbooks-oncall-postmortem]
inputs:
  required: [scope]
  optional: [period_days, paging_export, team]
outputs: [alert_inventory, noise_report, rule_changes, routing_changes, runbook_gaps]
---

# Alert Tuning Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
COLLECT → CLASSIFY → PROPOSE CHANGES → TEST → SAFETY CHECK → REVIEW → REPORT
   1          2             3             4          5            6        7
```

Run every 2–4 weeks, or when on-call gets more than about two pages per shift.

## Stage 1: COLLECT

**Agent:** sre-engineer

- Alert inventory from rule files in Git (name, severity, team, `for`, runbook_url).
- Firing history for the period (default 30 days) from the `ALERTS` series or Alertmanager/AMP; paging export (pages, night pages, ack time, resolution notes) if the user provides one.
- Active and expired silences (read-only: `amtool silence query`).

**Gate:** inventory complete; data sources and gaps listed.

## Stage 2: CLASSIFY

**Agent:** sre-engineer

Each alert gets one class from `alertmanager-alerting`: actionable, noisy, duplicate, wrong severity, dead. Also flag: missing runbook, missing owner, silenced for more than 7 days.

**Gate:** every alert classified with evidence (fire count, action taken or not).

## Stage 3: PROPOSE CHANGES

**Agent:** sre-engineer

| Class | Change |
|-------|--------|
| Noisy | Raise `for:`, change threshold, or replace with SLO burn-rate alert |
| Duplicate | Inhibit rule or delete one |
| Wrong severity | Change `severity` label and route |
| Dead | Add a unit test proving it can fire, or delete |
| No runbook | Runbook stub |

**Gate:** each change has a reason and expected effect (e.g. "−40 pages/month").

## Stage 4: TEST

**Agent:** sre-engineer

- `promtool test rules` replaying a past noisy period (should not fire) and a real incident (must still fire). `amtool check-config`, route tests.

**Gate:** no real incident from the period would have been missed.

## Stage 5: SAFETY CHECK

**Agent:** incident-commander

- For each deleted or downgraded alert: was it the first signal in any incident in the last 90 days? If yes, keep it or replace it with something equivalent.

**Gate:** no detection gap introduced.

## Stage 6: REVIEW

**Agent:** change-gatekeeper

## Stage 7: REPORT

| Alert | Fires (30d) | Actionable % | Class | Change | Expected effect |
|-------|-------------|--------------|-------|--------|-----------------|

Plus: pages per shift before/after (expected), runbook coverage %, silences to remove (as `commands_for_human`).

## State snapshot

```yaml
workflow_state:
  workflow: alert-tuning
  scope: <team|cluster>
  period_days: 30
  alerts_total: 0
  alerts_changed: 0
  current_stage: <1-7>
```
