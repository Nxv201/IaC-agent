---
name: iac-cost-audit
description: "Monthly cost review: explain where money went and why it moved, find waste and rightsizing, check tag coverage, rank savings by value, risk and effort, and route the changes. Read-only."
trigger: /iac-cost-audit
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L0
agents_used: [platform-lead, finops-analyst, sre-engineer, cloud-architect, iac-engineer, mlops-engineer]
inputs:
  required: [period]
  optional: [environments, budget, previous_report]
outputs: [cost_report, savings_backlog, follow_up_changes]
---

# Cost Audit Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
COLLECT → EXPLAIN → FIND WASTE → TAG COVERAGE → RISK CHECK → PRIORITISE → ROUTE
   1         2          3             4              5            6          7
```

## Stage 1: COLLECT

**Agent:** finops-analyst

- Spend by service, account, environment, cost-allocation tag for the period and the previous period (Cost Explorer / CUR).

**Gate:** both periods available; currency and data source stated.

## Stage 2: EXPLAIN

**Agent:** finops-analyst

- Top movers (largest absolute increase / decrease) with the driver: new resources, usage growth, pricing change, data transfer.

**Gate:** each top mover has an explanation or is marked "unexplained".

## Stage 3: FIND WASTE

**Agent:** finops-analyst (with mlops-engineer for GPU spend)

- Idle / orphaned: unattached EBS, old snapshots, unused Elastic IPs, idle load balancers, stopped instances with storage.
- Rightsizing with 14+ days of utilisation (p95 / peak).
- NAT Gateway and cross-AZ data transfer; missing VPC endpoints.
- Commitment coverage (Savings Plans / RIs) for steady baseline.
- GPU utilisation and idle time.

## Stage 4: TAG COVERAGE

**Agent:** finops-analyst

- Share of spend without `Environment`, `Owner`, `CostCenter`. Untagged spend cannot be allocated.

## Stage 5: RISK CHECK

**Agent:** sre-engineer

- For each saving that touches capacity (downsizing, fewer replicas, Spot, removing standby): impact on SLOs and resilience.

**Gate:** each capacity-related saving has a risk rating.

## Stage 6: PRIORITISE

**Agent:** finops-analyst

| Resource | Action | Saving / month | Risk | Effort | Score |
|----------|--------|----------------|------|--------|-------|

Score = saving ÷ (risk × effort). Structural options (architecture, commitments) are listed separately for cloud-architect and the user.

## Stage 7: ROUTE

**Agent:** platform-lead

- Approved savings in code → **infra-change** workflow (iac-engineer).
- Commitment purchases and deletions → `commands_for_human` / decision for the user.
- Recurring tag gaps → cloud-governance-engineer for a tag policy.

## State snapshot

```yaml
workflow_state:
  workflow: cost-audit
  period: <YYYY-MM>
  total_spend: <amount currency>
  change_vs_previous: <amount / %>
  savings_identified: <amount / month>
  current_stage: <1-7>
```
