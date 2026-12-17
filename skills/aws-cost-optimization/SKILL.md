---
name: aws-cost-optimization
description: "AWS cost analysis and optimisation: Cost Explorer / CUR queries, cost allocation tags, Infracost for plan cost deltas, common waste patterns, rightsizing with Compute Optimizer, Graviton, Spot, Savings Plans vs Reserved Instances, storage and data-transfer savings. Read-only analysis."
version: 0.1.0
category: aws
triggers: ["cost", "billing", "cost explorer", "cur", "infracost", "savings plan", "reserved instance", "spot", "rightsizing", "nat cost", "data transfer"]
used_by: [finops-analyst, cloud-architect, mlops-engineer, iac-engineer, cloud-ops-engineer]
related_skills: [aws-networking, observability, terraform-aws]
anti_patterns:
  - "Rightsizing on average utilisation"
  - "Buying commitments for spiky or shrinking workloads"
  - "Deleting 'unused' resources without checking owner and backups"
  - "Optimising cost in a way that breaks an SLO without saying so"
---

# AWS Cost Optimisation

## See the money

- Activate cost allocation tags (`Environment`, `Owner`, `CostCenter`) in Billing; they only apply from activation onward.
- Cost Explorer for quick views; **CUR 2.0 / Data Exports** to S3 + Athena for detail.

```bash
aws ce get-cost-and-usage --time-period Start=2026-11-01,End=2026-12-01 \
  --granularity MONTHLY --metrics UnblendedCost \
  --group-by Type=DIMENSION,Key=SERVICE
```

## Plan cost delta

```bash
infracost breakdown --path plan.json          # cost of the planned state
infracost diff --path plan.json               # monthly delta vs current
```

State assumptions (region, 730 h/month, usage) for usage-based items.

## Common waste

| Item | How to find |
|------|-------------|
| Unattached EBS volumes | `aws ec2 describe-volumes --filters Name=status,Values=available` |
| Old snapshots / AMIs | `describe-snapshots --owner-ids self`, age and source AMI in use? |
| Unused Elastic IPs | `describe-addresses` without `AssociationId` |
| Idle load balancers | CloudWatch `RequestCount` ≈ 0 for 14 days |
| Stopped instances with large EBS | `describe-instances` state stopped |
| NAT processing for S3 / ECR traffic | Cost Explorer usage type `NatGateway-Bytes`; add VPC endpoints |
| Cross-AZ transfer | Usage type `DataTransfer-Regional-Bytes` |
| Log groups without retention | `describe-log-groups` with no `retentionInDays` |
| gp2 volumes | Move to gp3 (cheaper per GB, baseline IOPS included) |

## Rightsizing

- AWS Compute Optimizer recommendations (EC2, ASG, EBS, Lambda, ECS on Fargate).
- Need ≥ 14 days of data; judge by p95 / max for CPU, memory (needs CloudWatch agent), network.
- Graviton (arm64) instances usually give better price-performance if the software supports arm64.

## Purchase options

| Option | Fits | Note |
|--------|------|------|
| On-Demand | Spiky, new, unknown | Baseline price |
| Compute Savings Plans | Steady baseline across EC2, Fargate, Lambda; flexible family / region | 1 or 3 years |
| EC2 Instance Savings Plans / RIs | Very stable, fixed family and region | Bigger discount, less flexible |
| Spot | Fault-tolerant: batch, CI, stateless with checkpoints, ML training | Can be interrupted with 2-minute notice |

Commit only to the baseline observed for 30+ days; state the break-even month.

## Storage

S3 lifecycle rules and Intelligent-Tiering for unknown access patterns; expire incomplete multipart uploads; ECR lifecycle policies for old images.

## Report format

| Resource | Action | Saving / month | Risk | Effort | Owner |
|----------|--------|----------------|------|--------|-------|

Rank by saving ÷ (risk × effort). Deletions and purchases go to `commands_for_human` / user decision.
