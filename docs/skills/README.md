# Skills: gói kiến thức theo nền tảng

## Skill là gì?

Agent trả lời câu hỏi **"ai làm việc này và được làm đến đâu"** (vai trò, quy tắc, mức quyền).
Skill trả lời câu hỏi **"làm việc này trên nền tảng X thì đúng chuẩn ra sao"** (cấu trúc thư mục,
cấu hình mẫu, lệnh plan, checklist, lỗi hay gặp).

Ví dụ: `iac-engineer` là vai trò viết hạ tầng bằng code. Khi việc là Terraform, nó đọc skill
`terraform-aws`; khi việc là CloudFormation, nó đọc skill `cloudformation`. Kiến thức Terraform
không cần nằm trong prompt của agent.

Tách như vậy có ba lợi ích:

1. **Prompt agent ngắn và ổn định.** Đổi phiên bản provider hay thêm mẹo mới chỉ cần sửa một skill.
2. **Dùng lại được.** `aws-iam-security` dùng chung cho cloud-security, secops, governance, iac, cicd.
3. **Nạp đúng lúc.** Claude Code chỉ đọc toàn bộ skill khi việc khớp với mô tả, nên không tốn
   ngữ cảnh cho kiến thức không liên quan.

Skill **không bao giờ nâng quyền** của agent. Một skill có thể nhắc tới `terraform apply` để giải
thích, nhưng agent vẫn chỉ chạy plan (L1) và đưa lệnh apply vào `commands_for_human`.

## Ba loại skill trong repo

| Loại | Ví dụ | Ai dùng | Gọi thế nào |
|------|-------|---------|-------------|
| Luật chung | `iac-preamble` | Mọi agent (nạp sẵn qua `skills:`) | Không gọi trực tiếp |
| Workflow và điều phối | `iac-infra-change`, `iac-multi-review`, `iac-orchestration` | Phiên chính của Claude Code | `/iac-<tên>` hoặc nói bằng lời |
| Kiến thức nền tảng | `terraform-aws`, `slo-engineering`… | Agent chuyên môn | Agent tự đọc khi cần |

## Cấu trúc một skill

```
skills/
  terraform-aws/
    SKILL.md
```

Phần đầu `SKILL.md` là YAML:

| Trường | Ý nghĩa |
|--------|---------|
| `name` | Tên skill, trùng tên thư mục |
| `description` | Mô tả ngắn. Claude Code dựa vào đây để quyết định có nạp skill hay không |
| `triggers` | Từ khóa gợi ý khi nào dùng |
| `used_by` | Agent dùng skill này |
| `related_skills` | Skill nên đọc kèm |
| `anti_patterns` | Những việc skill khuyên tránh; agent coi chúng là cờ đỏ khi review |

Phần thân là kiến thức thực hành: mẫu code, lệnh chỉ đọc / plan, checklist review.

## Cài đặt

Claude Code tìm skill trong thư mục `skills` của `~/.claude/` (toàn máy) hoặc `.claude/` (theo dự án):

```bash
# Toàn máy
mkdir -p ~/.claude/skills
cp -r skills/* ~/.claude/skills/

# Hoặc theo dự án
mkdir -p .claude/skills
cp -r skills/* .claude/skills/
```

Mỗi skill phải nằm trong thư mục riêng có file `SKILL.md`, đúng như trong repo.

## Cách dùng

Có ba cách, từ tự động đến chủ động:

1. **Để agent tự nạp.** Mỗi agent có trường `skills:` trong frontmatter và một dòng nhắc trong
   prompt. Khi bạn gọi `iac-engineer` cho việc Terraform, nó đọc `terraform-aws` trước khi làm.
2. **Để Claude Code tự chọn.** Khi câu hỏi khớp với `description` của skill (ví dụ "viết
   bucket S3 bằng Terraform"), Claude Code tự nạp skill dù bạn không gọi agent nào.
3. **Gọi đích danh.** Viết thẳng trong câu hỏi: "dùng skill `aws-networking` để review VPC này".

Ví dụ:

```
Dùng iac-engineer: thêm một RDS PostgreSQL cho môi trường staging bằng Terraform,
theo skill terraform-aws và aws-networking. Chạy plan và tóm tắt.
```

## Danh sách skill AWS

| Skill | Nội dung chính | Agent dùng |
|-------|----------------|------------|
| [terraform-aws](../../skills/terraform-aws/SKILL.md) | Bố cục repo, state S3 có khóa, pin phiên bản, bảo vệ tài nguyên có dữ liệu, import, đọc plan | iac-engineer, change-gatekeeper, cloud-governance-engineer, mlops-engineer, cloud-ops-engineer, developer-platform-engineer |
| [cloudformation](../../skills/cloudformation/SKILL.md) | DeletionPolicy, change set là bước plan, đọc `Replacement`, drift, stack policy | iac-engineer, change-gatekeeper, cloud-governance-engineer |
| [eks-gitops](../../skills/eks-gitops/SKILL.md) | Ai sở hữu gì, Argo CD app-of-apps, manifest chuẩn, Pod Identity, Karpenter, External Secrets | k8s-platform-engineer, iac-engineer, cicd-engineer, mlops-engineer, sre-engineer, developer-platform-engineer, cloud-architect |
| [aws-iam-security](../../skills/aws-iam-security/SKILL.md) | Quyền tối thiểu, OIDC, SCP, KMS, S3 public, CloudTrail, GuardDuty | cloud-security-engineer, secops-engineer, cloud-governance-engineer, iac-engineer, cicd-engineer, cloud-architect, cloud-ops-engineer |
| [aws-networking](../../skills/aws-networking/SKILL.md) | VPC nhiều AZ, NAT và VPC endpoint, security group, Transit Gateway, PrivateLink, DNS | cloud-architect, iac-engineer, cloud-security-engineer, finops-analyst |
| [observability](../../skills/observability/SKILL.md) | Metrics, logs, traces; SLI và cảnh báo burn-rate ở cả CloudWatch và Prometheus | sre-engineer, incident-commander, k8s-platform-engineer, cicd-engineer, mlops-engineer, cloud-ops-engineer, developer-platform-engineer |
| [aws-cost-optimization](../../skills/aws-cost-optimization/SKILL.md) | Cost Explorer, Infracost, các kiểu lãng phí, rightsizing, Savings Plans, Spot | finops-analyst, cloud-architect, mlops-engineer, iac-engineer, cloud-ops-engineer |

## Danh sách skill SRE

Nhóm skill đi sâu vào Prometheus và Grafana. Skill `observability` ở trên là phần tổng quan; các skill dưới đây là phần thực hành chi tiết.

| Skill | Nội dung chính | Agent dùng |
|-------|----------------|------------|
| [prometheus-promql](../../skills/prometheus-promql/SKILL.md) | kube-prometheus-stack, AMP, ServiceMonitor, loại metric, cardinality, mẫu PromQL, recording rule, `promtool` | sre-engineer, k8s-platform-engineer, incident-commander, mlops-engineer, cloud-ops-engineer |
| [alertmanager-alerting](../../skills/alertmanager-alerting/SKILL.md) | Nguyên tắc cảnh báo, page và ticket, routing, inhibit, silence, `amtool`, đo độ ồn | sre-engineer, incident-commander, k8s-platform-engineer, cloud-ops-engineer |
| [grafana-dashboards](../../skills/grafana-dashboards/SKILL.md) | Dashboard dạng code (ConfigMap, grafana-operator, Terraform), AMG, bố cục RED/USE/SLO, biến | sre-engineer, k8s-platform-engineer, incident-commander, developer-platform-engineer, mlops-engineer |
| [slo-engineering](../../skills/slo-engineering/SKILL.md) | Chọn SLI, tài liệu SLO, chính sách error budget, cảnh báo burn rate nhiều cửa sổ, Sloth/Pyrra | sre-engineer, incident-commander, developer-platform-engineer, mlops-engineer |
| [runbooks-oncall-postmortem](../../skills/runbooks-oncall-postmortem/SKILL.md) | Mẫu runbook, trực ca, mẫu postmortem không đổ lỗi, việc cần làm tốt | sre-engineer, incident-commander, cloud-ops-engineer, secops-engineer |
| [capacity-load-testing](../../skills/capacity-load-testing/SKILL.md) | Tín hiệu bão hòa, headroom, dự báo, quota AWS, load test k6 | sre-engineer, k8s-platform-engineer, cloud-architect, finops-analyst, mlops-engineer |

## Viết thêm skill

1. Tạo `skills/<ten-skill>/SKILL.md` theo cấu trúc trên. Tên viết thường, nối bằng dấu gạch ngang.
2. Viết `description` cụ thể: nêu công nghệ và loại việc, để Claude Code nạp đúng lúc.
3. Chỉ dùng lệnh chỉ đọc hoặc plan trong phần "lệnh agent được chạy". Lệnh thay đổi hạ tầng
   ghi rõ là dành cho con người.
4. Thêm tên agent vào `used_by`, rồi thêm tên skill vào trường `skills:` và dòng **Skills** của agent đó.
5. Thêm một dòng vào bảng ở trang này.
