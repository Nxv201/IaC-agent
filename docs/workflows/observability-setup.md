# Workflow dựng hệ thống giám sát (observability-setup)

Dùng khi bắt đầu có Prometheus, Alertmanager và Grafana cho một cluster hoặc một tài khoản AWS.
Nền tảng lý thuyết: [Giám sát với Prometheus và Grafana](../concepts/prometheus-grafana.md).

```text
1 Yêu cầu → 2 Thiết kế → 3 Viết code (trong cluster song song AWS) → 4 Cảnh báo và dashboard nền
→ 5 Bảo mật và chi phí → 6 Cổng duyệt → 7 Bàn giao
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Phạm vi, số service, thời gian lưu dữ liệu, ai nhận cảnh báo | platform-lead | Lưu 15 ngày hay 1 năm dẫn tới thiết kế và chi phí rất khác nhau |
| 2 | Chọn tự cài trên EKS, AMP + AMG, hay CloudWatch; ghi thành ADR | cloud-architect, sre-engineer | Quyết định khó đổi về sau, cần lý do bằng văn bản |
| 3 | Helm values + Argo CD Application; Terraform cho AMP/AMG/IAM, chạy plan | k8s-platform-engineer, iac-engineer | Mọi thứ là code, đi qua GitOps hoặc plan |
| 4 | Cảnh báo nền (target mất, node lỗi, đĩa sắp đầy, pod khởi động lại liên tục, chứng chỉ sắp hết hạn) và dashboard nền | sre-engineer | Có ngay mức bảo vệ tối thiểu trước khi làm SLO từng service |
| 5 | Grafana có đăng nhập SSO, khóa webhook nằm trong Secret; ước tính chi phí | cloud-security-engineer, finops-analyst | Grafana mở công khai là lỗ hổng hay gặp; AMP tính tiền theo lượng dữ liệu |
| 6 | Duyệt thay đổi | change-gatekeeper | Như mọi thay đổi hạ tầng khác |
| 7 | Link PR, lệnh cho người chạy, cách kiểm tra cảnh báo thử tới đúng kênh | platform-lead | Bạn biết chính xác cần làm gì tiếp |

## Ví dụ

```text
Chạy workflow observability-setup. Môi trường: staging. Một cluster eks-staging,
khoảng 20 service, lưu 30 ngày, cảnh báo gửi Slack #oncall-staging.
```

Bước tiếp theo sau workflow này: chạy [slo-definition](slo-definition.md) cho từng service quan trọng.
