---
name: terraform-aws
description: "Terraform on AWS: repository layout, S3 remote state with native locking, provider and module pinning, default_tags, data protection for stateful resources, import blocks, reading plans for replace/delete, static checks. Plan-only usage."
version: 0.1.0
category: aws
triggers: ["terraform", "tfstate", "terraform plan", "hcl", "aws provider", "tflint", "checkov", "drift"]
used_by: [iac-engineer, change-gatekeeper, cloud-governance-engineer, mlops-engineer, cloud-ops-engineer, developer-platform-engineer]
related_skills: [aws-iam-security, aws-networking, aws-cost-optimization]
anti_patterns:
  - "One giant state for every environment and component"
  - "Local state or remote state without locking"
  - "Floating provider or module versions"
  - "Re-planning and applying instead of applying the reviewed plan file"
  - "Using -target as a normal workflow"
  - "terraform state rm/mv by hand to fix problems"
---

# Terraform on AWS

## Repository layout

```text
infra/
  modules/                  # reusable modules, versioned (git tag or registry)
    vpc/  eks/  rds/
  live/
    dev/
      network/  main.tf backend.tf providers.tf terraform.tfvars
      eks/
    staging/ ...
    prod/ ...
```

- One state per **environment × component** (network, eks, data, app). Small states = small blast radius and fast plans.
- Cross-component values through `terraform_remote_state` outputs or SSM parameters, not copy-paste.

## Remote state

```hcl
terraform {
  required_version = ">= 1.10"
  backend "s3" {
    bucket       = "acme-tfstate-prod"
    key          = "prod/network/terraform.tfstate"
    region       = "ap-southeast-1"
    encrypt      = true
    use_lockfile = true   # S3 native locking (Terraform >= 1.10); DynamoDB locking is deprecated
  }
}
```

State bucket: versioning on, Block Public Access on, SSE-KMS, access limited to the CI role and admins.

## Providers and tags

```hcl
terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 6.0" }
  }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Environment = var.environment
      Owner       = var.owner
      CostCenter  = var.cost_center
      ManagedBy   = "terraform"
    }
  }
}
```

Pin modules: `source = "git::https://...//modules/vpc?ref=v1.4.0"` or a registry `version`. Commit `.terraform.lock.hcl`.

## Protect stateful resources

```hcl
resource "aws_db_instance" "main" {
  # ...
  deletion_protection = true
  skip_final_snapshot = false
  lifecycle { prevent_destroy = true }
}
```

Same for S3 buckets with data, DynamoDB tables (`deletion_protection_enabled`), EFS, KMS keys.

## Import existing resources (code, not CLI)

```hcl
import {
  to = aws_s3_bucket.logs
  id = "acme-app-logs"
}
```

Then `terraform plan -generate-config-out=generated.tf` (review and clean the output). The plan shows the import; nothing changes until apply.

## Commands allowed for agents (L1)

| Purpose | Command |
|---------|---------|
| Format / validate | `terraform fmt -check -recursive`, `terraform validate` |
| Lint / scan | `tflint`, `checkov -d .`, `trivy config .` |
| Plan | `terraform plan -out=plan.tfplan -lock-timeout=5m` |
| Plan for the gate | `terraform show -json plan.tfplan > plan.json` |
| Drift | `terraform plan -refresh-only -detailed-exitcode` (exit 2 = drift) |

Never: `apply`, `destroy`, `import` (CLI), `state rm/mv/push`, `force-unlock`, `taint`, `-auto-approve`.

## Reading a plan

```bash
jq -r '.resource_changes[] | select(.change.actions != ["no-op"]) | "\(.change.actions | join(",")) \(.address)"' plan.json
```

| Actions | Meaning | Gate |
|---------|---------|------|
| `create` | new | normal |
| `update` | in place | normal |
| `delete,create` or `create,delete` | **replace** | NEEDS_APPROVAL if stateful |
| `delete` | removal | NEEDS_APPROVAL; L4 if data |

Common hidden replacements: changing `identifier` / `name` of RDS, `availability_zone` of EBS, `subnet_id` of an instance, `engine` of RDS, KMS key on an existing encrypted resource.

## Review checklist

- [ ] State scoped per env × component, locking on
- [ ] Versions pinned, lock file committed
- [ ] Mandatory tags via `default_tags`
- [ ] Stateful resources protected
- [ ] No secrets in variables / tfvars (use `aws_secretsmanager_secret` + runtime read, or `manage_master_user_password` for RDS)
- [ ] No hard-coded account IDs / ARNs where data sources work
- [ ] Plan shows no unexplained replace / delete
