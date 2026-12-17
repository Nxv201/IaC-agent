---
name: iac-capacity-review
description: "Quarterly or pre-event capacity review: measure peaks and saturation per layer, check quotas and scaling limits, forecast, optionally plan a non-prod load test, and propose sized and priced changes. Load tests and changes are run by humans."
trigger: /iac-capacity-review
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L1
agents_used: [platform-lead, sre-engineer, k8s-platform-engineer, iac-engineer, finops-analyst, cloud-architect, change-gatekeeper]
skills_used: [capacity-load-testing, prometheus-promql, slo-engineering, eks-gitops, aws-cost-optimization]
inputs:
  required: [scope]
  optional: [event_date, expected_peak_multiplier, services]
outputs: [capacity_table, forecast, quota_findings, load_test_plan, proposed_changes, cost_delta]
---

# Capacity Review Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
SCOPE → MEASURE → LIMITS & QUOTAS → FORECAST → (LOAD TEST PLAN) → PROPOSE → PRICE → REVIEW → REPORT
  1        2             3              4              5              6        7       8        9
```

## Stage 1: SCOPE

**Agent:** platform-lead

- Services and environments; the reason (quarterly review or a known event with date and expected multiplier, e.g. 3× for a sale).

## Stage 2: MEASURE

**Agent:** sre-engineer

- 30–90 days of peaks per service and per layer from `capacity-load-testing` (pods, HPA, nodes, IPs, databases, queues), and the SLI at those peaks.

**Gate:** peak and first saturating resource known for each service.

## Stage 3: LIMITS AND QUOTAS (parallel)

| Agent | Checks |
|-------|--------|
| k8s-platform-engineer | HPA min/max, PDBs, Karpenter NodePool limits, pod density, VPC CNI IPs |
| iac-engineer | RDS/ElastiCache classes and connection limits, ASG max, subnets' free IPs, AWS service quotas (read-only queries) |

**Gate:** every limit that would block peak × multiplier is listed.

## Stage 4: FORECAST

**Agent:** sre-engineer

- Trend from history (`predict_linear`, weekly peaks) and the event multiplier; date when each resource crosses the headroom target, including the one-AZ-lost case.

## Stage 5: LOAD TEST PLAN (optional)

**Agent:** sre-engineer

- When the forecast relies on untested scaling, write a k6 plan for staging/perf: goal, traffic model, thresholds tied to SLOs, safety and abort conditions. The run command goes to `commands_for_human`.

## Stage 6: PROPOSE

**Agent:** sre-engineer with cloud-architect (if topology must change)

- Changes: HPA/NodePool limits, instance classes, read replicas, quota increase requests, caching. Each change goes through **infra-change** when approved.

## Stage 7: PRICE

**Agent:** finops-analyst: monthly cost delta per change; cheaper alternatives (Graviton, Spot for stateless, scheduled scaling for the event only).

## Stage 8: REVIEW

**Agent:** change-gatekeeper for any change proposals bundled into PRs.

## Stage 9: REPORT

| Service | Resource | Peak now | Limit | Forecast at event | Action | Cost delta | By when |
|---------|----------|----------|-------|-------------------|--------|------------|---------|

## State snapshot

```yaml
workflow_state:
  workflow: capacity-review
  scope: <services>
  event_date: <date|none>
  blocking_limits: []
  load_test_planned: false
  current_stage: <1-9>
```
