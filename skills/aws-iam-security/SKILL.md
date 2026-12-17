---
name: aws-iam-security
description: "AWS identity and security baseline: least-privilege IAM policies, roles over users, SSO and OIDC, permission boundaries, SCPs, IAM Access Analyzer, encryption with KMS, S3 public access, CloudTrail, GuardDuty and Security Hub, secrets handling. For reviewing and writing secure configuration."
version: 0.1.0
category: aws
triggers: ["iam", "policy", "least privilege", "kms", "scp", "guardduty", "security hub", "cloudtrail", "access key", "secrets manager", "s3 public"]
used_by: [cloud-security-engineer, secops-engineer, cloud-governance-engineer, iac-engineer, cicd-engineer, cloud-architect, cloud-ops-engineer]
related_skills: [terraform-aws, aws-networking, eks-gitops]
anti_patterns:
  - "Action * with Resource *"
  - "IAM users with long-lived access keys for workloads or CI"
  - "Trust policies that allow any principal or any GitHub repository"
  - "Disabling CloudTrail or GuardDuty to reduce noise or cost"
  - "Deleting a compromised key or instance before capturing evidence"
---

# AWS IAM and Security Baseline

## Identity

| Who | Mechanism |
|-----|-----------|
| People | IAM Identity Center (SSO) with permission sets; MFA; no IAM users |
| Workloads on AWS | IAM roles (instance profile, Pod Identity / IRSA, Lambda execution role) |
| CI/CD | OIDC federation to a role scoped to repo and branch |
| Break-glass | Few, monitored, MFA, alarms on use |

Root: MFA on, no access keys, used only for root-only tasks.

## Least-privilege policy

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "ReadOrderEvents",
    "Effect": "Allow",
    "Action": ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"],
    "Resource": "arn:aws:sqs:ap-southeast-1:123456789012:order-events"
  }]
}
```

Rules: specific actions, specific resources, conditions where useful (`aws:SourceVpce`, `aws:PrincipalTag`, `aws:RequestedRegion`). Start narrow; use IAM Access Analyzer policy generation from CloudTrail to tighten.

## OIDC trust for GitHub Actions (example)

```json
"Condition": {
  "StringEquals": { "token.actions.githubusercontent.com:aud": "sts.amazonaws.com" },
  "StringLike":   { "token.actions.githubusercontent.com:sub": "repo:acme/orders-api:ref:refs/heads/main" }
}
```

Never `repo:*` or an org-wide wildcard for a deploy role.

## Organisation guardrails (SCP ideas)

Deny leaving the organisation; deny disabling CloudTrail, GuardDuty, Config, Security Hub; deny regions not in use; deny root actions in member accounts; protect the break-glass and security roles from modification.

## Data protection

- KMS customer-managed keys for sensitive data; key policy grants only the roles that need it; rotation on.
- S3: Block Public Access at account level; bucket policies require TLS (`aws:SecureTransport`); Object Ownership = BucketOwnerEnforced.
- EBS default encryption on per region; RDS / Aurora encrypted at creation (cannot encrypt in place later).

## Logging and detection

| Service | Baseline |
|---------|----------|
| CloudTrail | Organisation trail, all regions, log file validation, logs in a separate log-archive account |
| GuardDuty | Enabled in every region and account, delegated admin in the security account |
| Security Hub | Enabled with AWS Foundational Security Best Practices and CIS standards |
| IAM Access Analyzer | Organisation analyzer for external access; unused access analyzer |
| AWS Config | Recording on, aggregator in the security account |

## Secrets

Secrets Manager (rotation) or SSM Parameter Store SecureString. Apps read at runtime via role. Never in code, tfvars, CloudFormation defaults, container images, logs.

## Severity quick guide

| Severity | Examples |
|----------|----------|
| Critical | `*:*` policies; admin trust to external account; 0.0.0.0/0 on 22/3389/DB ports; public bucket with private data; secret in code; CloudTrail off |
| High | Unencrypted data store; wildcard on iam/kms/s3 actions; IMDSv1; access keys > 90 days |
| Medium | Missing conditions; broad internal CIDRs; no MFA on a human role |

## Read-only commands useful for review

`aws iam get-account-authorization-details`, `aws accessanalyzer list-findings`, `aws guardduty list-findings`, `aws securityhub get-findings`, `aws iam generate-credential-report` + `get-credential-report`, `aws s3control get-public-access-block`.
