---
name: infra-change
description: "End-to-end flow for one infrastructure change: scope, design if needed, code and plan, security and cost review in parallel, gate, then hand the apply to a human and verify."
trigger: iac-agent:workflow:infra-change
version: 0.1.0
max_permission_level: L1
agents_used: [platform-lead, cloud-architect, iac-engineer, k8s-platform-engineer, cloud-security-engineer, finops-analyst, cloud-governance-engineer, change-gatekeeper, sre-engineer]
inputs:
  required: [task_description, environment]
  optional: [change_ticket, repo_paths]
outputs: [plan_file_or_diff, review_findings, gate_verdict, commands_for_human, verification_report]
---

# Infra Change Workflow

```text
SCOPE → DESIGN? → BUILD & PLAN → REVIEW (security ∥ cost ∥ policy) → GATE → HUMAN APPLY → VERIFY
  1        2           3                    4                         5          6          7
```

## Stage 1: SCOPE

**Agent:** platform-lead

- Classify: AWS resources (IaC) or inside Kubernetes (GitOps), or both.
- Confirm the environment from evidence (account, workspace, kube context, tags).
- Decide whether the topology changes (new VPC, new region, new data store, new public entry point). If yes → Stage 2; otherwise skip to Stage 3.

**Gate:** environment confirmed by two signals; change type decided.

## Stage 2: DESIGN (only if topology changes)

**Agent:** cloud-architect

- Options with trade-offs, chosen design, ADR, acceptance criteria.

**Gate:** ADR written; acceptance criteria present.

## Stage 3: BUILD & PLAN

**Agent:** iac-engineer (AWS resources) and/or k8s-platform-engineer (cluster objects)

- Minimal code diff; `fmt` / `validate` / lint / static scan.
- Plan (`terraform plan -out`, change set, `kubectl diff`, `argocd app diff`) saved for review.
- Change summary: create / update / replace / delete with addresses.
- Blast radius and rollback plan.

**Gate:** plan exists and matches the diff; no unexplained replace / delete; blast radius and rollback written.

## Stage 4: REVIEW (parallel)

| Agent | Runs when | Returns |
|-------|-----------|---------|
| cloud-security-engineer | IAM, network, encryption, public exposure, secrets, RBAC touched; always for prod | PASS / PASS_WITH_FINDINGS / BLOCK |
| finops-analyst | Resources created, resized or removed | cost_delta, WITHIN_BUDGET / OVER_THRESHOLD |
| cloud-governance-engineer | Pre-merge policies exist | policy results (audit / deny) |

**Gate:** no security BLOCK; no deny-mode policy failure. Findings go back to Stage 3, then re-run Stage 4 for what changed.

## Stage 5: GATE

**Agent:** change-gatekeeper

- Reads the plan itself plus all Stage 4 verdicts. Returns PASS / NEEDS_APPROVAL / BLOCKED with evidence.
- Writes the exact apply command for the reviewed plan file / change set / Git merge.

**Gate:** verdict PASS (non-prod) or NEEDS_APPROVAL (prod or destructive) with a complete command.

## Stage 6: HUMAN APPLY

**Actor:** the user. Agents do not run this stage.

- Run the command from `commands_for_human` against the stated environment, or merge the GitOps PR.
- Report back the output.

## Stage 7: VERIFY

**Agents:** iac-engineer / k8s-platform-engineer, sre-engineer

- Re-run plan / diff: expect no changes.
- Check the acceptance criteria and the service health signals (SLO, alarms) for a short window.
- If unhealthy → present the rollback plan to the user.

**Gate:** empty plan after apply; health signals normal.

## State snapshot

```yaml
workflow_state:
  workflow: infra-change
  environment: <dev|staging|prod>
  current_stage: <1-7>
  completed: []
  plan_ref: <path or change set ARN>
  verdicts: { security: , cost: , policy: , gate: }
  next_action: <text>
```
