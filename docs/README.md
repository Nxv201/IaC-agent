# Tài liệu IaC Agent

Bộ tài liệu này dành cho cả người mới vào mảng DevOps / SRE / cloud. Mỗi khái niệm mà
các agent dựa vào đều được giải thích ở đây bằng ngôn ngữ đơn giản, kèm ví dụ và cách
agent áp dụng nó.

## Bắt đầu

1. [Bắt đầu nhanh](getting-started.md): cài agent, gọi agent đầu tiên, các ví dụ thường dùng.
2. [Tổng quan các agent](agents-overview.md): ai làm gì, ai bàn giao cho ai, nên gọi agent nào.
3. [Dùng với GitHub Copilot](copilot.md): cài và gọi agent trong VS Code, Copilot CLI và Copilot cloud agent; lớp bảo vệ khác gì Claude Code.

## Học qua demo

[Demo demo-shop](../examples/demo-shop/README.md): làm theo 5 bước, từ cài đặt tới postmortem, với code và kết quả mẫu đã commit sẵn.

## Workflows

[Các kịch bản nhiều agent](workflows/README.md) cho các việc lặp lại: thay đổi hạ tầng, xử lý sự cố, phát hiện drift, kiểm toán chi phí, rà soát bảo mật, đưa service mới lên production, và nhóm SRE: dựng giám sát, định nghĩa SLO, giảm cảnh báo ồn, postmortem, rà soát năng lực. Mỗi bài giải thích lý do của từng bước.

## Skills

[Skills](skills/README.md) là các gói kiến thức theo nền tảng (Terraform, CloudFormation, EKS, IAM, mạng, observability, chi phí, và nhóm SRE: Prometheus, Alertmanager, Grafana, SLO, runbook, năng lực). Agent đọc skill khi cần thay vì mang mọi kiến thức trong prompt. Trang này giải thích skill là gì, cách cài và cách gọi.

## Khái niệm nền

Đọc theo thứ tự nếu bạn mới bắt đầu:

| # | Khái niệm | Vì sao cần biết | Agent liên quan |
|---|-----------|-----------------|-----------------|
| 1 | [Infrastructure as Code](concepts/infrastructure-as-code.md) | Nền tảng của mọi thứ trong repo này | iac-engineer |
| 2 | [Plan và apply](concepts/plan-vs-apply.md) | Lý do agent chỉ chạy plan | iac-engineer, change-gatekeeper |
| 3 | [Mức quyền L0 đến L4](concepts/permission-levels.md) | Agent được làm gì, không được làm gì | tất cả |
| 4 | [Drift](concepts/drift.md) | Khi hạ tầng thật khác với code | iac-engineer |
| 5 | [GitOps](concepts/gitops.md) | Cách thay đổi đi vào Kubernetes | k8s-platform-engineer |
| 6 | [Bảo mật cloud cơ bản](concepts/cloud-security-basics.md) | IAM, quyền tối thiểu, mạng, mã hóa | cloud-security-engineer |
| 7 | [CI/CD và chiến lược phát hành](concepts/cicd-and-release-strategies.md) | Từ commit tới người dùng | cicd-engineer |
| 8 | [SLI, SLO và error budget](concepts/slo-error-budget.md) | Đo độ tin cậy bằng con số | sre-engineer |
| 9 | [Xử lý sự cố](concepts/incident-response.md) | Mức độ, vai trò chỉ huy, postmortem | incident-commander |
| 10 | [SecOps và phân loại cảnh báo](concepts/secops-triage.md) | Khi có dấu hiệu bị tấn công | secops-engineer |
| 11 | [FinOps](concepts/finops.md) | Hiểu và kiểm soát chi phí cloud | finops-analyst |
| 12 | [Policy as code và landing zone](concepts/policy-as-code.md) | Luật của tổ chức chạy tự động | cloud-governance-engineer |
| 13 | [Nền tảng cho developer (IDP) và golden path](concepts/internal-developer-platform.md) | Giúp dev tự phục vụ mà vẫn đúng chuẩn | developer-platform-engineer |
| 14 | [Quản lý máy ảo: AMI, vá lỗi, cấu hình](concepts/vm-fleet-management.md) | Khi còn chạy EC2 | cloud-ops-engineer |
| 15 | [MLOps: hạ tầng cho machine learning](concepts/mlops-infrastructure.md) | GPU, huấn luyện, serving | mlops-engineer |
| 16 | [Giám sát với Prometheus và Grafana](concepts/prometheus-grafana.md) | Metric, PromQL, Alertmanager, dashboard | sre-engineer |
| 17 | [Thiết kế cảnh báo và on-call](concepts/alerting-oncall.md) | Cảnh báo đáng tin, trực ca bền vững, postmortem | sre-engineer, incident-commander |
| 18 | [Hoạch định năng lực và load test](concepts/capacity-planning.md) | Chịu được cao điểm, cái gì hết trước | sre-engineer |
| 19 | [Các agent phối hợp thế nào](concepts/multi-agent-collaboration.md) | Điều phối, đánh giá đa chiều, phản biện chéo | platform-lead, tất cả |

## Quy ước

- Thuật ngữ tiếng Anh được giữ nguyên khi đó là từ người làm nghề thường dùng (plan, apply, drift…), kèm giải thích tiếng Việt ở lần đầu.
- Mọi ví dụ dùng AWS, Terraform, CloudFormation và Kubernetes (EKS), vì đó là stack hiện tại.
