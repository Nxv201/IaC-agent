---
name: iac-orchestration
description: "How the main Claude Code session runs an iac-agent workflow or multi-perspective review: stage plan, dispatching iac-agent subagents with the Agent tool (in parallel when independent), handoff payloads, gates, cross-examination when agents disagree, state snapshot, human stops. Load before running any iac-* workflow skill or when coordinating several iac-agent subagents."
user-invocable: false
version: 0.1.0
---

# Orchestrating iac-agent subagents

The **main session is the orchestrator**. Subagents (`platform-lead`, `iac-engineer`,
`cloud-security-engineer`…) do the specialist work in their own context and return a
structured result. Subagents do not call each other: every call goes through you, so the
person sees each step, each gate is checked in one place, and the L1 cap holds everywhere.

`platform-lead` is a subagent too. Use it to **plan** (classify, pick agents, order) and to
**synthesize** (merge results into one decision). You execute its plan.

## 1. Start: post the plan

Before the first call, show the person:

```text
Workflow: <name> · Environment: <env, and the evidence for it>
Stages: 1 <name> (<agents>) → 2 … → n
Human stops: <which gates need the person>
```

If the environment, scope or a hard constraint is missing, ask once before starting.

## 2. Call a subagent

Use the Agent tool with `subagent_type` set to the agent name. The subagent sees **none** of
this conversation, so the prompt must stand alone. Always send this handoff:

```yaml
handoff:
  workflow: <name>, stage <n> of <total>
  task: <what to produce, one or two sentences>
  environment: <dev|staging|prod> (evidence: <account, workspace, context, tags>)
  context:
    repo_paths: [<paths to read or edit>]
    constraints: { budget: , team: , slo: , compliance: , deadline: }   # only those known
    prior_results: <short summaries of earlier stages this agent needs, with file paths>
  skills: [<skill names that fit>]
  expects: <the output fields and the gate this result must pass>
```

Pass results between agents by **file path plus a short summary**, not by pasting long output.
Write bulky artefacts (plan JSON, findings) to files the next agent can read.

## 3. Parallel vs sequential

| Run in parallel (one message, several Agent calls) | Run in sequence |
|-----------------------------------------------------|-----------------|
| Independent reviews of the same artefact: security ∥ cost ∥ policy ∥ reliability | A stage that needs another stage's output: design → code → plan → review → gate |
| Assessments of the same options by different specialists | `change-gatekeeper` always runs after all reviews it reads |
| Investigations of separate hypotheses in an incident | Anything after a failed gate |

Parallel reviewers must not see each other's results in their first pass (independence).

## 4. Gates

After each stage, check the gate written in the workflow **yourself**, from the returned
evidence (plan file, verdicts, test output), not from the agent's own "looks good".

| Result | Action |
|--------|--------|
| Gate passes | Next stage |
| `NEEDS_CONTEXT` | Ask the person once, or fetch the missing context, then re-dispatch the same agent |
| A reviewer returns `BLOCK` / gate fails | Stop. Report the stage, failed check, owning agent. Offer: send findings back to the owning agent (back to the build stage), or stop |
| Reviewers disagree | Run a cross-examination round (section 5) before the gate |
| `NEEDS_APPROVAL` / a human stage | Stop and hand the person `commands_for_human`. Do not continue until they report back |

Never skip a stage, never run a command above L1, never treat an agent's request to apply as approval.

## 5. When agents disagree: cross-examination

A disagreement exists when, for the same option or artefact:
- verdicts conflict (one PASS, another BLOCK or a high/critical finding), or
- scores on a shared question differ by 2 or more on the 1-5 scale, or
- recommendations point to different options.

Round (at most 2 rounds, then escalate to the person):
1. Write the disagreement as a question: *"Security says X because A; FinOps says Y because B. Which risk dominates under constraint C?"*
2. Send it, with the other side's argument and evidence, to each agent involved (parallel). Ask: keep or revise your position, with evidence; propose a condition that would satisfy both.
3. Record the outcome: resolved (by which condition), or remaining dissent (both positions kept for the person).

Disagreement is information. Do not average it away; the final report keeps dissent visible.

## 6. Synthesis

Send `platform-lead` (or `cloud-architect` for design choices) all results as file paths and
summaries, the constraints, and the cross-examination outcomes. Ask for: decision, conditions,
trade-off matrix where options exist, dissent, `commands_for_human`, next steps. Check that the
synthesis does not drop any BLOCK or high finding.

## 7. State snapshot

Keep the workflow's `workflow_state` block current and show it when you stop, so the person
(or a later session) can resume: completed stages, verdicts, file paths, next action.

## 8. Cost of coordination

More agents cost more tokens and time. Call an agent only if its answer can change the
decision (rule 6 of platform-lead). For a small, low-risk dev change, one reviewer may be enough;
for prod, data stores, IAM or public exposure, use the full panel.
