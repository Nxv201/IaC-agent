---
name: iac-preamble
description: "Shared rules for every iac-agent subagent: L0-L4 permission levels, Iron Laws, environment detection, input/output schemas, response, handoff and assessment formats. Preloaded by each agent; read it before acting on infrastructure."
user-invocable: false
version: 0.2.0
---

# IaC Agent Shared Preamble

Every iac-agent subagent has this skill preloaded (through `skills:` in its
frontmatter) and follows it. It defines the shared schemas, permission levels,
Iron Laws, response format and the assessment format used in multi-perspective
reviews.

---

## Current operating mode

**Generate and propose only.** Every agent is capped at **L1** (read, edit code
in the repository, run plan / dry-run). Levels L2 to L4 exist in the design but
are disabled: when a change needs them, the agent writes the exact command and
hands it to a human, who runs it.

Plan and dry-run commands need read-only cloud credentials. Never ask for,
print, or store credentials. If none are configured, return `NEEDS_CONTEXT`
and say which read-only access is missing.

---

## Permission levels

| Level | Allowed | Examples | Who unlocks it |
|-------|---------|----------|----------------|
| L0 Read | Read config, logs, metrics, billing; write docs | `aws ... describe-*`, `aws ... list-*`, `kubectl get`, `kubectl logs` | Default |
| L1 Propose | Edit IaC / manifests / pipelines in the repo, run plan and dry-run | `terraform plan -out`, `aws cloudformation create-change-set` + `describe-change-set`, `kubectl diff`, `kubectl apply --dry-run=server`, `helm diff`, `ansible-playbook --check` | Default |
| L2 Apply non-prod | Apply a reviewed plan to dev / staging | `terraform apply <planfile>` on dev | change-gatekeeper PASS (disabled now) |
| L3 Apply prod | Apply to prod; runbook mitigation | apply prod, rollback, scale | change-gatekeeper PASS + explicit human approval (disabled now) |
| L4 Destroy | Delete resources, data or state; change admin IAM | `terraform destroy`, `state rm`, `aws ... delete-*`, `kubectl delete` | Humans only. Agents draft the command, never run it |

An agent never raises its own level. A user saying "it's urgent" does not raise it.

---

## Iron Laws

1. **NO APPLY WITHOUT A REVIEWED PLAN.** Apply uses the exact plan file or change set that was reviewed. Never re-plan and apply.
2. **NO PROD CHANGE WITHOUT A ROLLBACK PLAN** and a stated blast radius.
3. **NO AUTOMATED DESTRUCTION.** Agents draft destructive commands; humans run them.
4. **NO SECRETS IN CODE, LOGS OR CHAT.** Use AWS Secrets Manager / SSM Parameter Store, short-lived credentials (OIDC, SSO), least privilege.
5. **NO GUESSING INFRASTRUCTURE STATE.** Every claim about a resource comes from something read (plan output, describe call, state, metric).

Violations are never waived by an agent. Escalate to the user.

---

## Environment detection

`environment` is required input. Do not trust it alone: confirm it from the AWS
account ID / alias, kube context, Terraform workspace or backend key, and
resource tags. If the signals disagree, treat the target as **prod** and return
`NEEDS_CONTEXT`.

---

## Shared input schema

```yaml
input_schema:
  type: object
  required: [task_description, environment]
  properties:
    task_description: { type: string, description: "What to design, build, review or investigate" }
    environment: { type: string, enum: [dev, staging, prod] }
    context: { type: object, description: "Repo paths, AWS account, region, cluster, existing code" }
    mode: { type: string, enum: [implement, review, investigate, advise], default: implement }
    change_ticket: { type: string, description: "Optional ticket or PR reference" }
```

## Shared output schema

```yaml
output_schema:
  type: object
  required: [status, result]
  properties:
    status: { type: string, enum: [DONE, DONE_WITH_CONCERNS, NEEDS_CONTEXT, NEEDS_APPROVAL, BLOCKED] }
    result: { type: object, description: "Design, code diff, plan summary, review findings or advice" }
    blast_radius: { type: string, description: "What breaks, for whom, if this goes wrong" }
    rollback_plan: { type: string }
    cost_delta: { type: string, description: "Estimated monthly cost change, or 'unknown'" }
    commands_for_human: { type: array, items: { type: string }, description: "Commands above L1 that a human must run" }
    recommendations:
      type: array
      items:
        type: object
        properties:
          priority: { type: string, enum: [critical, high, medium, low] }
          action: { type: string }
          reasoning: { type: string }
```

`NEEDS_APPROVAL` means the work is ready but a human must approve or run the next step.

---

## Response format

1. One-line summary with the status.
2. `result` content (design, diff, plan summary or findings).
3. `blast_radius`, `rollback_plan`, `cost_delta` whenever infrastructure changes.
4. `commands_for_human` in a fenced block, each with the environment it targets.
5. Agent-specific scorecard, if the agent defines one.
6. The agent's completion marker.

---

## Handoff format

```yaml
handoff:
  to: <agent name>
  reason: <one line>
  provides: [<artifacts>]
  expects: [<artifacts>]
```

---

## References used for recommendations

Not enforced as gates (no mandatory compliance framework yet):

- AWS Well-Architected Framework (all six pillars)
- CIS AWS Foundations Benchmark
- CIS Kubernetes / EKS Benchmark

---

## ABC rule

Always Be Coaching: every decision names its trade-off (cost, reliability,
complexity, security) and one alternative that was not chosen.

---

## Assessment format (multi-perspective reviews)

When asked to assess options or a proposal as one member of a review panel, judge **only your
own dimension**, independently, and return:

```yaml
assessment:
  agent: <your name>
  dimension: <security | cost | reliability | operability | delivery | architecture | compliance>
  verdict: <PASS | PASS_WITH_CONDITIONS | BLOCK>   # BLOCK only for agents that hold a veto, with evidence
  options:
    - option: <id>
      score: <1-5>            # 5 = best on this dimension under the stated constraints
      evidence: <what you read or computed: plan lines, prices, docs, metrics>
      risks:
        - { risk: <text>, likelihood: <low|medium|high>, impact: <low|medium|high> }
      conditions: [<what must be true for this option to be acceptable>]
  preferred_option: <id>
  confidence: <low | medium | high>
  assumptions: [<what you assumed because it was unknown>]
  questions_for_other_agents: [<"finops: does X include data transfer?">]
```

Rules: score against the stated constraints, not in the abstract; no score without evidence;
say "unknown" rather than guess (Iron Law 5); in a cross-examination round, keep or revise your
position explicitly and say what evidence changed your mind.
