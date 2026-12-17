---
name: iac-drift-detection
description: "Find where live infrastructure differs from code, classify each difference, and route it to import, revert or owner decision. Read-only; never fixes drift by applying."
trigger: /iac-drift-detection
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L1
agents_used: [platform-lead, iac-engineer, k8s-platform-engineer, cloud-security-engineer, cloud-governance-engineer]
inputs:
  required: [environment]
  optional: [scope, repo_paths]
outputs: [drift_report, classification, follow_up_changes]
---

# Drift Detection Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
SCOPE → DETECT (IaC ∥ GitOps) → CLASSIFY → SECURITY TRIAGE → ROUTE → REPORT
  1            2                    3              4            5        6
```

## Stage 1: SCOPE

**Agent:** platform-lead

- Which environments, state files / stacks, clusters and Argo CD applications are in scope.

**Gate:** explicit list of targets.

## Stage 2: DETECT (parallel)

| Agent | Method |
|-------|--------|
| iac-engineer | `terraform plan -refresh-only -detailed-exitcode` per state; `detect-stack-drift` + `describe-stack-resource-drifts` per stack |
| k8s-platform-engineer | Argo CD / Flux sync status; `argocd app diff` for OutOfSync apps |

**Gate:** every target checked or listed as failed with the reason (e.g. missing read access).

## Stage 3: CLASSIFY

**Agent:** iac-engineer / k8s-platform-engineer

For each drifted item: resource, attribute, code value, live value, probable source (CloudTrail `userIdentity` for the change, if readable), and a recommendation:

| Recommendation | When |
|----------------|------|
| import / update code | The live change is intended and should stay |
| revert to code | The live change is wrong or temporary |
| ask owner | Intent unclear |

**Gate:** every item has a recommendation.

## Stage 4: SECURITY TRIAGE

**Agent:** cloud-security-engineer

- Flag drift that widens access or exposure (security groups, IAM policies, bucket policies, public access settings, KMS policies). These are high priority regardless of recommendation.

**Gate:** security-relevant drift flagged with severity.

## Stage 5: ROUTE

**Agent:** platform-lead

- "import / update code" and "revert to code" become changes that go through the **infra-change** workflow.
- Repeated manual drift on the same resource → ask cloud-governance-engineer for a preventive policy (e.g. a Config rule or SCP).

## Stage 6: REPORT

| Target | Item | Code | Live | Source | Recommendation | Security |
|--------|------|------|------|--------|----------------|----------|

## State snapshot

```yaml
workflow_state:
  workflow: drift-detection
  environment: <env>
  targets_checked: 0
  targets_failed: []
  drifted_items: 0
  current_stage: <1-6>
```
