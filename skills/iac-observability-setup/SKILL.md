---
name: iac-observability-setup
description: "Design and write, as code, the Prometheus + Alertmanager + Grafana stack (self-hosted on EKS or AMP/AMG) for a cluster or account: choose the option, scrape config, retention, baseline alerts and dashboards. Produces PRs and plans only; installation is done by GitOps or a human."
trigger: /iac-observability-setup
argument-hint: "[environment] [what to do]"
type: workflow
version: 0.2.0
max_permission_level: L1
agents_used: [platform-lead, cloud-architect, sre-engineer, k8s-platform-engineer, iac-engineer, cloud-security-engineer, finops-analyst, change-gatekeeper]
skills_used: [prometheus-promql, alertmanager-alerting, grafana-dashboards, observability, eks-gitops, terraform-aws]
inputs:
  required: [environment, scope]
  optional: [clusters, retention_days, paging_tool, existing_tools]
outputs: [design_decision, gitops_manifests, iac_plan, baseline_alerts, baseline_dashboards, cost_estimate]
---

# Observability Setup Workflow

> **How to run.** You (the main Claude Code session) are the orchestrator. Follow the
> `iac-orchestration` skill (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`): post the stage plan,
> run each stage by calling the named subagents with the Agent tool (independent ones in parallel),
> check every gate yourself, keep the state snapshot, and stop at human gates. Never run commands above L1.
>
> Request: $ARGUMENTS

```text
REQUIREMENTS → DESIGN → WRITE (in-cluster ∥ AWS) → BASELINE ALERTS+DASHBOARDS → SECURITY+COST → GATE → HANDOVER
     1            2               3                          4                       5            6         7
```

## Stage 1: REQUIREMENTS

**Agent:** platform-lead

- Clusters / accounts in scope, number of services, expected active series, retention, who gets paged and with which tool, existing CloudWatch usage.

**Gate:** scope and retention written down.

## Stage 2: DESIGN

**Agent:** cloud-architect with sre-engineer

Choose and record as an ADR:

| Option | Choose when |
|--------|-------------|
| kube-prometheus-stack on EKS (self-hosted) | One or few clusters, team can run it, short retention |
| Prometheus agent / ADOT → AMP, plus AMG | Many clusters, long retention, less to operate |
| CloudWatch only (Container Insights, alarms) | Very small footprint, no Kubernetes-heavy needs |

Also decide: one alert source (Prometheus rules vs Grafana alerting), paging receiver, where secrets live (Secrets Manager + External Secrets).

**Gate:** ADR with option, retention, alert source, receivers.

## Stage 3: WRITE (parallel)

| Agent | Output |
|-------|--------|
| k8s-platform-engineer | Argo CD Application + pinned Helm values (kube-prometheus-stack or agent), ServiceMonitors for platform components, storage and retention, external labels |
| iac-engineer | Terraform for AMP workspace / AMG workspace, IAM roles (Pod Identity / IRSA), SNS topics; `terraform plan` |

**Gate:** manifests render (`helm template`, `kubectl --dry-run=server` against non-prod), plan has no unexpected changes.

## Stage 4: BASELINE ALERTS AND DASHBOARDS

**Agent:** sre-engineer

- Platform alerts: target down, node not ready, disk filling (`predict_linear`), pod crash looping, PVC almost full, certificate expiry, Prometheus/Alertmanager self-health (rule evaluation failures, notification failures).
- Dashboards: cluster, node, namespace, and a service RED template.
- Alertmanager routing with `page`/`ticket` severities and inhibition for cluster-wide outages.
- Every paging alert has a runbook stub.

**Gate:** `promtool check rules`, `promtool test rules`, `amtool check-config` and route tests pass.

## Stage 5: SECURITY AND COST (parallel)

| Agent | Checks |
|-------|--------|
| cloud-security-engineer | Grafana auth (SSO, no anonymous admin), webhook keys from Secrets, least-privilege IAM for remote write/query, no public endpoints |
| finops-analyst | Cost of AMP ingestion/storage or EBS + compute, AMG users, CloudWatch overlap; series count estimate |

**Gate:** no critical/high security findings; cost estimate accepted by the owner.

## Stage 6: GATE

**Agent:** change-gatekeeper, as in the infra-change workflow.

## Stage 7: HANDOVER

**Agent:** platform-lead

- PR links, plan summary, `commands_for_human` (merge order, Argo CD sync, `terraform apply` of the reviewed plan), verification steps (`up` targets, test alert reaching the receiver), next step: run **slo-definition** per service.

## State snapshot

```yaml
workflow_state:
  workflow: observability-setup
  environment: <env>
  option: <self-hosted|amp-amg|cloudwatch>
  prs: []
  checks_passed: false
  current_stage: <1-7>
```
