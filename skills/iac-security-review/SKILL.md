---
name: iac-security-review
description: "Periodic security posture review of an AWS environment and its clusters: identity, network exposure, data protection, logging and detection, vulnerabilities, Kubernetes, with a ranked remediation backlog. Read-only."
trigger: /iac-security-review
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L0
agents_used: [platform-lead, cloud-security-engineer, secops-engineer, cloud-governance-engineer, cloud-ops-engineer, k8s-platform-engineer]
inputs:
  required: [environment]
  optional: [accounts, clusters, previous_report, reference_frameworks]
outputs: [findings_report, remediation_backlog, detection_gaps]
---

# Security Review Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
SCOPE → POSTURE (config) ∥ THREATS (runtime) ∥ VULNERABILITIES → COMPLIANCE → CONSOLIDATE → ROUTE
  1             2a                 2b                 2c                3            4           5
```

## Stage 1: SCOPE

**Agent:** platform-lead

- Accounts, regions, clusters, and the reference set (CIS AWS Foundations, CIS EKS, Well-Architected Security). No framework is mandatory yet; they are references.

## Stage 2a: POSTURE

**Agent:** cloud-security-engineer

| Area | Examples of checks |
|------|--------------------|
| Identity | Root usage and MFA, long-lived access keys, wildcard policies, unused roles, external trust (IAM Access Analyzer) |
| Network | Security groups open to 0.0.0.0/0 on admin / database ports, public subnets hosting private services, missing VPC flow logs |
| Data | Encryption at rest, S3 Block Public Access, public snapshots, KMS key policies |
| Logging | CloudTrail organisation trail, log file validation, log retention |
| Kubernetes | Public API endpoint, RBAC cluster-admin bindings, privileged pods, missing NetworkPolicies |

## Stage 2b: THREATS

**Agent:** secops-engineer

- Open GuardDuty / Security Hub findings and their triage status.
- Detection gaps: services enabled in every region? alerts routed to someone?

## Stage 2c: VULNERABILITIES

**Agent:** secops-engineer with cloud-ops-engineer

- Inspector findings for EC2, ECR images, Lambda; prioritised P1-P4 (exploited in the wild, internet exposure).
- AMI age and patch compliance.

**Gate (2a-2c):** each area checked or listed as not checked with the reason.

## Stage 3: COMPLIANCE

**Agent:** cloud-governance-engineer

- Map findings to the reference controls; pass / fail per account with evidence.

## Stage 4: CONSOLIDATE

**Agent:** cloud-security-engineer

| Severity | Area | Resource | Issue | Reference | Fix | Owner agent |
|----------|------|----------|-------|-----------|-----|-------------|

Critical findings are listed first and reported to the user immediately, not only at the end.

## Stage 5: ROUTE

**Agent:** platform-lead

- Configuration fixes → **infra-change** workflow.
- Patches → cloud-ops-engineer.
- Detection gaps → secops-engineer.
- Recurring issues → cloud-governance-engineer for a preventive policy.
- Signs of active compromise → **incident-response** workflow, immediately.

## State snapshot

```yaml
workflow_state:
  workflow: security-review
  environment: <env>
  areas_checked: []
  findings: { critical: 0, high: 0, medium: 0, low: 0 }
  current_stage: <1-5>
```
