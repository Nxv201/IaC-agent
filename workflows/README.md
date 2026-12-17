# Workflows

A workflow is a fixed, multi-agent playbook for a recurring job. `platform-lead`
runs it stage by stage: each stage names the agent, what it receives, what it
must return, and a gate that must pass before the next stage.

Shared rules for every workflow:

- Read `agents/_shared/preamble.md`. All agents are capped at **L1**: nothing is
  applied, deployed, deleted or contained by an agent. Commands above L1 are
  collected in `commands_for_human`.
- A failed gate stops the workflow. Report the stage, the failed check and the
  agent that owns the fix. Do not skip stages.
- Keep a state snapshot after each stage so the workflow can resume.

| Workflow | Trigger | Use when |
|----------|---------|----------|
| [infra-change](infra-change.md) | `iac-agent:workflow:infra-change` | Any change to AWS resources or Kubernetes objects |
| [incident-response](incident-response.md) | `iac-agent:workflow:incident-response` | An alert fires or users report an outage |
| [drift-detection](drift-detection.md) | `iac-agent:workflow:drift-detection` | Scheduled or ad-hoc check that reality matches code |
| [cost-audit](cost-audit.md) | `iac-agent:workflow:cost-audit` | Monthly cost review |
| [security-review](security-review.md) | `iac-agent:workflow:security-review` | Periodic security posture review |
| [new-service-onboarding](new-service-onboarding.md) | `iac-agent:workflow:new-service-onboarding` | Bringing a new service to production |

Vietnamese explanations of each workflow: [`docs/workflows/`](../docs/workflows/README.md).
