---
name: cloudformation
description: "AWS CloudFormation: template structure, parameters and exports, DeletionPolicy / UpdateReplacePolicy, change sets as the plan step, reading Replacement in change sets, stack policies, drift detection, linting with cfn-lint and cfn-nag. Change-set-only usage."
version: 0.1.0
category: aws
triggers: ["cloudformation", "cfn", "change set", "stack", "cfn-lint", "sam template", "cdk synth"]
used_by: [iac-engineer, change-gatekeeper, cloud-governance-engineer]
related_skills: [terraform-aws, aws-iam-security]
anti_patterns:
  - "aws cloudformation deploy straight to prod (creates and executes a change set without review)"
  - "Stateful resources without DeletionPolicy and UpdateReplacePolicy"
  - "Secrets as plain parameters or defaults"
  - "Huge monolithic stacks near the resource limit"
---

# AWS CloudFormation

## Template essentials

```yaml
AWSTemplateFormatVersion: "2010-09-09"
Description: Orders database (prod)
Parameters:
  Environment: { Type: String, AllowedValues: [dev, staging, prod] }
Resources:
  OrdersDb:
    Type: AWS::RDS::DBInstance
    DeletionPolicy: Snapshot          # keep data if the resource or stack is deleted
    UpdateReplacePolicy: Snapshot     # keep data if an update forces replacement
    Properties:
      Engine: postgres
      ManageMasterUserPassword: true  # password lives in Secrets Manager
      StorageEncrypted: true
      DeletionProtection: true
      Tags:
        - { Key: Environment, Value: !Ref Environment }
Outputs:
  DbEndpoint:
    Value: !GetAtt OrdersDb.Endpoint.Address
    Export: { Name: !Sub "${AWS::StackName}-DbEndpoint" }
```

- `DeletionPolicy` / `UpdateReplacePolicy`: `Retain` or `Snapshot` for anything holding data.
- Stack-level tags (`--tags`) propagate to most resources; use them for mandatory tags.
- Exports create hard dependencies between stacks; prefer SSM parameters for loose coupling.
- Secrets: `{{resolve:secretsmanager:...}}` dynamic references, never `NoEcho` defaults.

## Change set = plan

```bash
aws cloudformation create-change-set \
  --stack-name orders-db-prod --change-set-name pr-142 \
  --template-body file://orders-db.yaml \
  --parameters ParameterKey=Environment,ParameterValue=prod \
  --capabilities CAPABILITY_NAMED_IAM
aws cloudformation wait change-set-create-complete --stack-name orders-db-prod --change-set-name pr-142
aws cloudformation describe-change-set --stack-name orders-db-prod --change-set-name pr-142
```

Creating a change set changes nothing. `execute-change-set` is the apply: a human runs it after the gate.

## Reading a change set

| Field | Watch for |
|-------|-----------|
| `Action` | `Add`, `Modify`, `Remove`, `Import`, `Dynamic` |
| `Replacement` | `True` = resource is recreated; `Conditional` = depends on other values; treat as True |
| `Scope` / `Details` | Which property triggers the change and whether it `RequiresRecreation` |

`Remove` or `Replacement: True/Conditional` on stateful resources → NEEDS_APPROVAL.

## Drift

```bash
id=$(aws cloudformation detect-stack-drift --stack-name orders-db-prod --query StackDriftDetectionId --output text)
aws cloudformation describe-stack-drift-detection-status --stack-drift-detection-id "$id"
aws cloudformation describe-stack-resource-drifts --stack-name orders-db-prod \
  --stack-resource-drift-status-filters MODIFIED DELETED
```

## Guardrails

- Stack policy denying `Update:Replace` and `Update:Delete` on stateful logical IDs.
- Termination protection on prod stacks.
- Linters: `cfn-lint`, `cfn-nag` (security), `cfn-guard` for policy rules.

## Commands allowed for agents (L1)

`validate-template`, `cfn-lint`, `cfn-nag_scan`, `create-change-set`, `describe-change-set`, `detect-stack-drift`, `describe-*`, `list-*`.

Never: `deploy`, `execute-change-set`, `create-stack`, `update-stack`, `delete-stack`, `delete-change-set` on someone else's change set.
