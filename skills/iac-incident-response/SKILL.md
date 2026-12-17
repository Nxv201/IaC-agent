---
name: iac-incident-response
description: "Restore service first, then find root cause: triage, change correlation, mitigation proposals run by a human, verification, communication and a blameless postmortem with owned action items."
trigger: /iac-incident-response
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L0
agents_used: [incident-commander, secops-engineer, sre-engineer, iac-engineer, k8s-platform-engineer, cloud-ops-engineer]
inputs:
  required: [incident_description, environment]
  optional: [started_at, dashboards, recent_changes]
outputs: [severity, timeline, mitigation_options, commands_for_human, status_updates, postmortem_draft, action_items]
---

# Incident Response Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
TRIAGE → WHAT CHANGED → (SECURITY?) → MITIGATE → VERIFY → COMMUNICATE → POSTMORTEM → FOLLOW-UP
   1          2              3            4          5          (all)          6            7
```

Communication runs alongside every stage: `incident-commander` drafts a status update at each stage change.

## Stage 1: TRIAGE

**Agent:** incident-commander

- Confirm impact from data (error rate, latency, affected users / endpoints).
- Set severity (SEV1-4); start the timeline in UTC.

**Gate:** severity set with evidence.

## Stage 2: WHAT CHANGED

**Agent:** incident-commander

- Look in the window before the start: deploys, Argo CD syncs, Terraform / CloudFormation runs, config changes, CloudTrail write events, AWS Health events.
- List suspected causes with evidence and confidence.

**Gate:** at least one hypothesis with evidence, or an explicit "no recent change found".

## Stage 3: SECURITY CHECK (conditional)

**Agent:** secops-engineer

- Runs when there are signs of compromise: unknown IAM activity, new access keys or users, traffic to unusual destinations, crypto-mining patterns, data egress spikes.
- Treat as SEV1 until ruled out; preserve evidence before any mitigation.

**Gate:** classified as true / false positive, or escalated with containment proposals.

## Stage 4: MITIGATE

**Agent:** incident-commander (proposes), the user (runs)

- 1-3 options, most reversible first: roll back the last change, turn off a feature flag, scale out, shift traffic.
- Each option: exact command, target, expected effect, risk, reversible yes / no, evidence to capture first.

**Gate:** user picked an option and ran it. Agents never run mitigations.

## Stage 5: VERIFY

**Agent:** incident-commander with sre-engineer

- Recovery confirmed from metrics, not from "the command succeeded".
- If not recovered → back to Stage 2 with the new evidence.

**Gate:** SLIs back within target for an agreed window.

## Stage 6: POSTMORTEM

For SEV1/SEV2 hand over to the **postmortem** workflow for the full process; the bullets below are the minimum.

**Agent:** incident-commander

- Blameless postmortem draft: summary, impact (users, duration, error budget used), timeline, root cause, contributing factors, what went well / badly, action items.

**Gate:** every action item has an owner agent and a priority.

## Stage 7: FOLLOW-UP

**Agents:** sre-engineer (alerts, SLOs, runbooks), iac-engineer / k8s-platform-engineer / cloud-ops-engineer (fixes, each through the infra-change workflow), secops-engineer (detections, if security-related)

**Gate:** action items tracked as tickets.

## State snapshot

```yaml
workflow_state:
  workflow: incident-response
  severity: <SEV1-4>
  current_stage: <1-7>
  started_at: <UTC>
  mitigated_at: <UTC or null>
  hypotheses: []
  next_action: <text>
```
