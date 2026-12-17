# Workflow đưa service mới lên production (new-service-onboarding)

Dùng khi một service mới cần đi từ ý tưởng tới chạy thật. Đây là workflow dài nhất vì nó
ghép gần như mọi agent lại.

```text
1 Yêu cầu → 2 Thiết kế → 3 Dựng khung → 4 Hạ tầng → 5 Trong cluster → 6 Pipeline
→ 7 Độ tin cậy → 8 Review → 9 Sẵn sàng production → 10 Bạn đưa lên từng môi trường
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Service làm gì, ai sở hữu, lưu lượng, độ trễ, dữ liệu và độ nhạy cảm | platform-lead | Không có chủ sở hữu và phân loại dữ liệu thì các bước sau đoán mò |
| 2 | Chạy trên gì (EKS / ECS / Lambda), kho dữ liệu, public hay nội bộ, RTO/RPO | cloud-architect | Quyết định khó đổi nhất nằm ở đây |
| 3 | Sinh repo từ golden path nếu có | developer-platform-engineer | [Golden path](../concepts/internal-developer-platform.md) cho sẵn mọi thứ đúng chuẩn |
| 4 | Database, queue, bucket, IAM role, DNS, chứng chỉ | iac-engineer | Hạ tầng AWS đi qua plan như mọi thay đổi khác |
| 5 | Manifest, probe, giới hạn tài nguyên, NetworkPolicy, ứng dụng Argo CD | k8s-platform-engineer | Qua [GitOps](../concepts/gitops.md), không `kubectl apply` |
| 6 | Build, test, quét, ký image, cập nhật tag, duyệt trước prod | cicd-engineer | [Chuỗi cung ứng](../concepts/cicd-and-release-strategies.md) an toàn từ đầu |
| 7 | SLO, cảnh báo burn rate, dashboard, runbook | sre-engineer | [SLO](../concepts/slo-error-budget.md) có từ ngày đầu, không đợi sự cố mới thêm |
| 8 | Review bảo mật và ước tính chi phí | cloud-security-engineer, finops-analyst | Biết trước rủi ro và tiền |
| 9 | Danh sách kiểm tra sẵn sàng production, cổng kiểm tra từng môi trường | sre-engineer, change-gatekeeper | Một danh sách chung để không quên backup, rollback, người trực |
| 10 | dev → staging → prod, mỗi bước bạn apply rồi xác minh | **Bạn** | Đưa lên dần để lỗi lộ ra ở môi trường rẻ trước |

## Danh sách sẵn sàng production (bước 9)

SLO đã định nghĩa · cảnh báo có runbook · health check · đã ước tính tải và giới hạn
autoscaling · chạy nhiều AZ · backup bật và **đã thử restore** · rollback đã ghi và đã thử ·
có người trực được chỉ định.

## Ví dụ

```text
Chạy workflow new-service-onboarding.
Service: notification-api gửi email và push. Nhóm sở hữu: growth.
Khoảng 50 request/giây giờ cao điểm, dữ liệu: địa chỉ email (nhạy cảm).
```
