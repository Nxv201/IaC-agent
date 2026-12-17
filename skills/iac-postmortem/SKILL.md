---
name: iac-postmortem
description: "Blameless postmortem after an incident: build a sourced timeline, quantify impact and error budget spent, analyse contributing factors, write specific action items with owners, and route them to agents as tickets. Runs after incident-response or on its own."
trigger: /iac-postmortem
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L0
agents_used: [platform-lead, incident-commander, sre-engineer, secops-engineer, change-gatekeeper]
skills_used: [runbooks-oncall-postmortem, slo-engineering, prometheus-promql]
inputs:
  required: [incident_summary, time_window]
  optional: [incident_channel_export, alerts, change_ids, severity]
outputs: [postmortem_document, action_items, runbook_updates, alert_changes]
---

# Postmortem Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
GATHER → TIMELINE → IMPACT → ANALYSE → ACTION ITEMS → REVIEW → TRACK
   1         2         3         4           5            6        7
```

Required for SEV1/SEV2, error budget spend above 20% in one event, data loss, or security incidents. Start within 2 working days while memory is fresh.

## Stage 1: GATHER

**Agent:** incident-commander

- Incident channel export, alert history, deploy and Argo CD sync history, merged PRs, CloudTrail events in the window, status page updates. Read-only.
- If security was involved, secops-engineer supplies its own evidence log; do not duplicate or alter it.

**Gate:** sources listed; missing sources noted.

## Stage 2: TIMELINE

**Agent:** incident-commander

- UTC timeline with source per line: first bad metric point, first alert, acknowledgement, escalation, each mitigation, recovery, all-clear.
- Compute time to detect, acknowledge, mitigate, resolve.

**Gate:** every entry has a source.

## Stage 3: IMPACT

**Agent:** sre-engineer

- Users/requests affected, duration, error budget spent per affected SLO (PromQL over the window), SLO state after the incident and what the error budget policy now requires.

## Stage 4: ANALYSE

**Agent:** incident-commander with sre-engineer

- Contributing factors across change process, detection, capacity, dependencies, runbooks, tooling. Five-whys per factor. Blameless wording: systems and conditions, not people.
- What went well, what went badly, where we got lucky.

**Gate:** at least one factor about detection and one about prevention considered.

## Stage 5: ACTION ITEMS

**Agent:** sre-engineer

| Action | Type | Owner agent/team | Acceptance criteria | Due |
|--------|------|------------------|---------------------|-----|

Routing: IaC fixes → iac-engineer; in-cluster → k8s-platform-engineer; alerts and runbooks → sre-engineer (run **alert-tuning** if needed); process → change-gatekeeper; security → cloud-security-engineer.

**Gate:** every item specific, testable, owned and dated.

## Stage 6: REVIEW

**Agent:** change-gatekeeper checks the document is complete and blameless; the human owner runs the review meeting.

## Stage 7: TRACK

**Agent:** platform-lead: list of tickets to create (as `commands_for_human` or a ticket list), and a reminder to verify closure at the next review.

## State snapshot

```yaml
workflow_state:
  workflow: postmortem
  incident: <id>
  severity: <SEV>
  error_budget_spent: <percent>
  action_items: 0
  current_stage: <1-7>
```
