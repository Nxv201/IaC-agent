---
name: iac-new-service-onboarding
description: "Take a new service from idea to production-ready: requirements, design, scaffold from the golden path, infrastructure, cluster objects, pipeline, SLOs and alerts, security and cost review, readiness review, then promotion through dev, staging and prod by a human."
trigger: /iac-new-service-onboarding
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L1
agents_used: [platform-lead, cloud-architect, developer-platform-engineer, iac-engineer, k8s-platform-engineer, cicd-engineer, sre-engineer, cloud-security-engineer, finops-analyst, change-gatekeeper]
inputs:
  required: [service_description]
  optional: [owner_team, traffic_estimate, data_classification, dependencies]
outputs: [design, repository_scaffold, infra_changes, manifests, pipeline, slo_and_alerts, readiness_report]
---

# New Service Onboarding Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
REQUIREMENTS → DESIGN → SCAFFOLD → INFRA → CLUSTER → PIPELINE → RELIABILITY → REVIEW → READINESS → PROMOTE
      1           2         3         4        5          6            7           8          9          10
```

## Stage 1: REQUIREMENTS

**Agent:** platform-lead

- What the service does, owner, expected traffic, latency target, data it stores and its sensitivity, dependencies, regions.

**Gate:** owner and data classification known.

## Stage 2: DESIGN

**Agent:** cloud-architect

- Runtime (EKS / ECS / Lambda), data stores, exposure (public / internal), HA level and RTO/RPO, ADR if it adds new topology.

**Gate:** design and acceptance criteria written.

## Stage 3: SCAFFOLD

**Agent:** developer-platform-engineer

- Generate the repository from the golden path template when one exists (Dockerfile, chart values, pipeline, catalog entry, default SLOs). If no template fits, record what was missing as a platform improvement.

## Stage 4: INFRA

**Agent:** iac-engineer

- Data stores, queues, buckets, IAM roles for service accounts, DNS, certificates; plan per environment.

## Stage 5: CLUSTER

**Agent:** k8s-platform-engineer

- Manifests / Helm values, probes, resources, PDB, NetworkPolicy, Argo CD Application per environment; diff.

## Stage 6: PIPELINE

**Agent:** cicd-engineer

- Build, test, scan, sign, push to ECR, bump the image tag in the GitOps repo; manual approval before prod; OIDC to AWS.

## Stage 7: RELIABILITY

**Agent:** sre-engineer

- SLIs / SLOs, burn-rate alerts, dashboard, runbook per alert, canary metrics for cicd-engineer.

## Stage 8: REVIEW (parallel)

- cloud-security-engineer: IAM, exposure, data protection, RBAC, pipeline permissions.
- finops-analyst: monthly cost estimate per environment.
- sre-engineer: reliability of the design against the target SLO.

Parallel Agent calls with the same brief; cross-examine where they disagree (`iac-orchestration` section 5).
Design choices with real alternatives in Stage 2 (runtime, data store, exposure) go through `iac-multi-review`.

**Gate:** no security BLOCK; cost estimate acknowledged by the user.

## Stage 9: READINESS

**Agent:** sre-engineer, then change-gatekeeper

- Production readiness checklist (SLO, alerts, health checks, capacity, resilience, backups and restore test, rollback, on-call owner).
- Gatekeeper checks plans and diffs for each environment.

**Gate:** no readiness blockers; gate verdict per environment.

## Stage 10: PROMOTE

**Actor:** the user, using `commands_for_human` and GitOps merges

- dev → verify → staging → verify → prod (with approval). Each step follows the infra-change workflow's HUMAN APPLY and VERIFY stages.

## State snapshot

```yaml
workflow_state:
  workflow: new-service-onboarding
  service: <name>
  current_stage: <1-10>
  environments_live: []
  blockers: []
```
