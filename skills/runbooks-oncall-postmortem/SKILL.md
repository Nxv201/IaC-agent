---
name: runbooks-oncall-postmortem
description: "Operational writing for SRE: runbook template linked from alerts, on-call rotation and handover, on-call health metrics, blameless postmortem template, timeline building from alerts/deploys/CloudTrail, five-whys and contributing factors, action item quality and tracking. For writing runbooks and postmortems."
version: 0.1.0
category: sre
triggers: ["runbook", "playbook", "on-call", "oncall", "handover", "postmortem", "post-mortem", "incident review", "action items", "rca", "root cause"]
used_by: [sre-engineer, incident-commander, cloud-ops-engineer, secops-engineer]
related_skills: [alertmanager-alerting, slo-engineering, grafana-dashboards]
anti_patterns:
  - "Runbooks that say 'investigate' with no commands or links"
  - "Mitigation steps in a runbook that an agent could execute without a human"
  - "Postmortems that name a person as the root cause"
  - "Action items without owner, due date or ticket"
  - "Single root cause for a complex failure"
---

# Runbooks, On-call and Postmortems

## Runbook template (one per paging alert)

File: `runbooks/<service>/<alert-name>.md`, linked from the alert's `runbook_url`.

```markdown
# <AlertName>
**Meaning:** what the alert says about users, in one sentence.
**Impact:** who is affected and how badly.
**Dashboard:** <link with uid>   **Owner:** <team>   **Escalation:** <who, when>

## Check (read-only)
1. Is it real? <PromQL or dashboard panel>
2. What changed? Recent deploys (Argo CD history), infra changes (merged PRs), AWS Health events.
3. Scope: one AZ / one pod / all?

## Mitigate (human runs these)
| Situation | Action | Command | Rollback |
| Bad deploy | Roll back to previous revision | `argocd app rollback checkout <id>` | re-sync to HEAD |
| One AZ unhealthy | Shift traffic | <command> | <command> |

## Verify
SLI back under threshold for 15 minutes; alert resolved.

## Afterwards
Open incident record if users were affected; note anything the runbook missed.
```

Runbook rules: every command copy-pasteable, read-only checks first, each mitigation has a rollback, updated after each incident that used it. Agents write and review runbooks; mitigation commands always go to `commands_for_human`.

## On-call

| Practice | Guidance |
|----------|----------|
| Rotation | At least 6–8 people for a 24/7 single-site rotation, or follow-the-sun; one primary, one secondary |
| Handover | Written note each shift: open incidents, silences in place (and expiry), risky changes planned |
| Load | Aim for at most about two actionable pages per 12-hour shift; time to acknowledge tracked |
| Review | Weekly: every page reviewed, noisy ones go to the alert-tuning workflow |

On-call health metrics: pages per week, pages outside working hours, % actionable, MTTA, MTTR, repeat alerts.

## Postmortem

Required when: users affected above an agreed threshold, error budget spend > 20% in one event, data loss, security incident, or on request.

```markdown
# Postmortem: <title>   Status: draft | reviewed   Severity: SEV<n>
## Summary            2–3 sentences, plain language
## Impact             users / requests affected, duration, error budget spent, money if known
## Timeline (UTC)     detection, escalation, mitigation, resolution; each with source
## Root cause and contributing factors
## Detection          how we found out; could alerts have caught it earlier?
## What went well / what went badly / where we got lucky
## Action items
| # | Action | Type (prevent/detect/mitigate) | Owner | Ticket | Due |
```

### Building the timeline (read-only sources)

- Alert history: Alertmanager / AMP, `ALERTS` series, PagerDuty incident log.
- Changes: Argo CD sync history, Git merges, `aws cloudtrail lookup-events` for console or API changes.
- Metrics: SLI and error ratio over the window; first bad data point is the real start, not the alert time.
- Chat channel and status page updates.

### Analysis

- Ask "how did this make sense at the time?" rather than "who did it?". Blameless means focusing on systems and conditions.
- Use five-whys per contributing factor, not a single chain. Look at: change process, detection, capacity, dependencies, runbooks, tooling.
- Good action items are specific and verifiable ("add PDB minAvailable=2 to checkout, test with node drain in staging"), not "be more careful".
- Each action item maps to an owning agent/team: code fixes → iac-engineer / k8s-platform-engineer; alerts → sre-engineer; process → change-gatekeeper.

## Checklist

- [ ] Every paging alert has a runbook with checks, mitigations with rollback, and verification
- [ ] Postmortem blameless, timeline sourced, impact quantified with error budget
- [ ] Action items have owner, ticket and due date; tracked to closure
