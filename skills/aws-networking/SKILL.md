---
name: aws-networking
description: "AWS networking: VPC and subnet layout across AZs, CIDR planning, NAT gateways, VPC endpoints, security groups vs NACLs, Transit Gateway vs peering vs PrivateLink, Route 53, load balancers, flow logs. For designing and reviewing network changes."
version: 0.1.0
category: aws
triggers: ["vpc", "subnet", "cidr", "nat gateway", "security group", "nacl", "transit gateway", "peering", "privatelink", "vpc endpoint", "route 53", "alb", "nlb"]
used_by: [cloud-architect, iac-engineer, cloud-security-engineer, finops-analyst]
related_skills: [terraform-aws, aws-iam-security, aws-cost-optimization]
anti_patterns:
  - "Overlapping CIDRs between VPCs that may need to talk"
  - "Databases in public subnets"
  - "Security groups open to 0.0.0.0/0 on admin or database ports"
  - "Single NAT gateway for prod (one AZ failure takes egress down)"
  - "All S3 / ECR traffic through NAT instead of VPC endpoints"
---

# AWS Networking

## VPC layout (per environment)

```text
VPC 10.20.0.0/16  (3 AZs)
  public   /24 × 3   ALB, NAT gateways
  private  /20 × 3   EKS nodes, ECS tasks, EC2 app servers
  data     /24 × 3   RDS, ElastiCache (no route to the internet)
```

- Plan CIDRs for the whole organisation up front (IPAM). No overlaps between VPCs that might connect later.
- EKS needs many IPs (VPC CNI gives each pod a VPC IP): size private subnets generously or use prefix delegation.
- 3 AZs for prod, 2 acceptable for non-prod.

## Internet egress

| Option | Cost / resilience |
|--------|-------------------|
| NAT gateway per AZ | Resilient; hourly charge per gateway plus per-GB processing |
| Single NAT gateway | Cheaper; cross-AZ traffic charges and a single point of failure; fine for dev |
| VPC endpoints | Gateway endpoints for S3 and DynamoDB are free; interface endpoints (ECR, STS, Secrets Manager, CloudWatch) cost per hour per AZ but remove NAT processing and keep traffic private |

## Security groups vs NACLs

| | Security group | NACL |
|--|----------------|------|
| Level | ENI / instance | Subnet |
| State | Stateful | Stateless (return traffic needs rules) |
| Rules | Allow only | Allow and deny |
| Use | Primary control; reference other SGs instead of CIDRs | Coarse extra layer, e.g. deny a CIDR |

Reference by security group: `db-sg` allows 5432 from `app-sg`, not from `10.20.0.0/16`.

## Connecting networks

| Need | Choice |
|------|--------|
| Few VPCs, simple | VPC peering (non-transitive) |
| Many VPCs / accounts, on-prem | Transit Gateway (hub and spoke, route tables per domain) |
| Expose one service to other VPCs / accounts without full routing | PrivateLink (endpoint service behind an NLB) |
| On-prem | Site-to-Site VPN (quick), Direct Connect (stable bandwidth) |

## DNS and entry points

- Route 53 public zone for internet names, private hosted zones for internal names.
- ALB for HTTP(S) with WAF; NLB for TCP / PrivateLink / static IPs.
- TLS via ACM certificates.

## Visibility

VPC Flow Logs (to S3 for cost, CloudWatch for search) on prod at least; Reachability Analyzer to explain "why can't A reach B".

## Review checklist

- [ ] No overlapping CIDRs; room to grow
- [ ] Data tier has no internet route
- [ ] No 0.0.0.0/0 on admin / DB ports; SGs reference SGs
- [ ] NAT per AZ on prod; endpoints for S3 / ECR / STS where traffic is heavy
- [ ] Flow logs on
- [ ] Cross-AZ data transfer considered in the design
