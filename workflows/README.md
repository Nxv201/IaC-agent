# Workflows (moved)

Workflows are now **Claude Code skills** in [`skills/`](../skills/), named `iac-<workflow>`, so they can be
invoked with a slash command (`/iac-infra-change dev: add an SQS queue`) or picked by Claude when you
describe the job in plain words. The main session orchestrates them and calls the agents as subagents;
see [`skills/iac-orchestration/SKILL.md`](../skills/iac-orchestration/SKILL.md).

| Workflow skill | Use when |
|----------------|----------|
| [iac-infra-change](../skills/iac-infra-change/SKILL.md) | Any change to AWS resources or Kubernetes objects |
| [iac-incident-response](../skills/iac-incident-response/SKILL.md) | An alert fires or users report an outage |
| [iac-drift-detection](../skills/iac-drift-detection/SKILL.md) | Check that reality matches code |
| [iac-cost-audit](../skills/iac-cost-audit/SKILL.md) | Monthly cost review |
| [iac-security-review](../skills/iac-security-review/SKILL.md) | Periodic security posture review |
| [iac-new-service-onboarding](../skills/iac-new-service-onboarding/SKILL.md) | Bringing a new service to production |
| [iac-observability-setup](../skills/iac-observability-setup/SKILL.md) | Prometheus, Alertmanager, Grafana |
| [iac-slo-definition](../skills/iac-slo-definition/SKILL.md) | SLOs, burn-rate alerts, SLO dashboard for one service |
| [iac-alert-tuning](../skills/iac-alert-tuning/SKILL.md) | Too many pages, or every 2-4 weeks |
| [iac-postmortem](../skills/iac-postmortem/SKILL.md) | After a significant incident |
| [iac-capacity-review](../skills/iac-capacity-review/SKILL.md) | Quarterly, or before a traffic event |
| [iac-multi-review](../skills/iac-multi-review/SKILL.md) | Choosing between options: parallel specialist assessment, cross-examination, trade-off matrix, ADR |

Shared rules: [`skills/iac-preamble/SKILL.md`](../skills/iac-preamble/SKILL.md). All agents are capped at **L1**.

Vietnamese explanations: [`docs/workflows/`](../docs/workflows/README.md), and how agents collaborate:
[`docs/concepts/multi-agent-collaboration.md`](../docs/concepts/multi-agent-collaboration.md).
