---
name: iac-multi-review
description: "Multi-perspective review: several iac-agent specialists (architecture, security, cost, reliability, operations, compliance, delivery) assess the same proposal or options in parallel and independently, cross-examine where they disagree, then a synthesis produces a trade-off matrix and an ADR-style recommendation fitted to the stated constraints (budget, team, SLO, deadline, compliance). Use when choosing between designs or tools, before a significant or hard-to-reverse change, or whenever the person asks for the best option given their resources."
argument-hint: "[proposal or question] [constraints]"
type: workflow
trigger: /iac-multi-review
version: 0.1.0
max_permission_level: L1
agents_used: [platform-lead, cloud-architect, cloud-security-engineer, finops-analyst, sre-engineer, k8s-platform-engineer, iac-engineer, cloud-ops-engineer, cloud-governance-engineer, cicd-engineer, developer-platform-engineer, mlops-engineer, change-gatekeeper]
outputs: [options, assessments, disagreements, tradeoff_matrix, recommendation_adr]
---

# Multi-Perspective Review

> **How to run.** You (the main session) orchestrate, following the `iac-orchestration` skill
> (`${CLAUDE_SKILL_DIR}/../iac-orchestration/SKILL.md`). Specialists run as subagents; you never
> replace a specialist's judgement with your own. Nothing is applied: output is a recommendation.
>
> Request: $ARGUMENTS

```text
FRAME → OPTIONS → ASSESS (parallel, blind) → CROSS-EXAMINE → SYNTHESIZE → HUMAN DECIDES
  1        2              3                         4                5              6
```

## Stage 1: FRAME

**Agent:** platform-lead

Turn the request into a decision question and a constraint sheet. Ask the person once for
what is missing; unknown values are written as assumptions, never invented.

```yaml
decision: <one question, e.g. "How should demo-shop pool database connections?">
environment: <dev|staging|prod>
constraints:
  hard:            # an option that breaks one is out, whatever its score
    - budget_monthly_usd: <max>
    - compliance: <e.g. data must stay in ap-southeast-1>
    - deadline: <date>
  soft:            # shape the weights
    team: <size, skills, on-call capacity>
    slo: <targets>
    risk_appetite: <low|medium|high>
    growth: <expected load in 6-12 months>
assumptions: [<what we assume because nobody knows yet>]
```

**Gate:** decision question written; hard constraints listed (or explicitly "none").

## Stage 2: OPTIONS

**Agent:** cloud-architect (with the owning specialist, e.g. k8s-platform-engineer for in-cluster choices)

- 2 to 4 real options, always including "do the minimum / keep as is" when it is viable.
- Each option: one-paragraph description, what changes, rough cost, reversibility.

**Gate:** at least two options that each satisfy the hard constraints on paper.

## Stage 3: ASSESS (parallel, independent)

Pick the panel from the dimensions the decision touches. Default panel:

| Dimension | Agent | Typical question |
|-----------|-------|------------------|
| Architecture fit, complexity | cloud-architect | Does it fit the platform and stay simple? |
| Security | cloud-security-engineer | New exposure, IAM, data protection, secrets? (can BLOCK) |
| Cost | finops-analyst | Monthly cost now and at expected growth? |
| Reliability | sre-engineer | Effect on SLO, failure modes, blast radius, recovery? |
| Operability | k8s-platform-engineer / cloud-ops-engineer | Who runs it, upgrades, on-call load for this team? |
| Delivery | iac-engineer / cicd-engineer | Can it be built and rolled back safely as code? Effort? |
| Compliance | cloud-governance-engineer | Only when policies or regulated data are involved |

Add `mlops-engineer` or `developer-platform-engineer` when the decision is in their area.
Use 3 to 6 agents: fewer misses angles, more adds cost without new information.

Send **every agent the same brief** (decision, constraint sheet, options, repo paths) in one
message of parallel Agent calls. Do not include other agents' views: first-round answers must
be independent. Ask for the `assessment` block from the `iac-preamble` skill.

**Gate:** every panel member returned an assessment with evidence for each score.

## Stage 4: CROSS-EXAMINE

Find disagreements (see `iac-orchestration` section 5): verdict conflicts, score spread ≥ 2 on
the same question, different preferred options, or a risk one agent rates high that another did
not mention.

For each disagreement, run at most two rounds:
1. Send the involved agents the opposing argument and evidence. Ask: keep or revise, and what
   condition would make the option acceptable to both.
2. Record: `resolved` (with the condition, which becomes a requirement of the option) or
   `dissent` (both positions go into the ADR).

Also ask one agent to **red-team the current favourite**: "Assume this option failed in 12 months.
What is the most likely reason?" The answer becomes a risk or a condition.

**Gate:** every disagreement resolved or recorded as dissent; no BLOCK left unanswered.

## Stage 5: SYNTHESIZE

**Agent:** platform-lead (cloud-architect when it is mainly a design choice)

1. **Filter** options that break a hard constraint or carry an unresolved security BLOCK.
2. **Weight** the dimensions from the soft constraints, and show the weights. Starting point:

   | Constraint profile | Security | Reliability | Cost | Operability | Delivery | Fit |
   |--------------------|----------|-------------|------|-------------|----------|-----|
   | Small team, tight budget, dev/test | 20 | 15 | 25 | 25 | 10 | 5 |
   | Production, customer-facing SLO | 25 | 30 | 10 | 20 | 10 | 5 |
   | Regulated data | 35 | 20 | 10 | 15 | 10 | 10 |

   Adjust with reasons; the person can change them.
3. **Matrix:** options × dimensions with score (1-5), weighted total, and the main reason for each score.
4. **Sensitivity:** would the winner change if any single weight moved by ±10 points, or if the
   riskiest assumption is wrong? If yes, say so: the choice is close and depends on that factor.
5. **Recommendation as an ADR** (template below), including conditions from cross-examination,
   dissent, and what would make us revisit the decision.

## Stage 6: HUMAN DECIDES

Present the ADR and stop. The person chooses (often the recommendation, sometimes not: the
matrix exists so they can see why). The chosen option then goes through `iac-infra-change`
(or the relevant workflow) to be built, planned and gated.

## ADR template

```markdown
# ADR-<n>: <decision>
Status: Proposed · Date: <date> · Decided by: <person>
## Context and constraints
<constraint sheet: hard, soft, assumptions>
## Options
<one paragraph each>
## Assessment matrix
| Dimension (weight) | Option A | Option B | Option C |
| ... | score · reason | ... | ... |
| Weighted total | | | |
## Disagreements and how they were resolved
| Topic | Positions | Outcome |
## Recommendation
<option> because <reasons tied to the constraints>. Conditions: <list>.
Sensitivity: <does the result hold if weights/assumptions change>.
## Dissent
<positions not adopted, by whom, why kept>
## Revisit when
<signals that would change the decision: load, budget, team, incidents>
```

## State snapshot

```yaml
workflow_state:
  workflow: multi-review
  decision: <question>
  current_stage: <1-6>
  panel: []
  options: []
  disagreements: { open: 0, resolved: 0, dissent: 0 }
  adr_path: <path>
```
