# Postmortem INC-2026-12-10: demo-shop trả 5xx do cạn kết nối PostgreSQL (giả lập)

Workflow: `postmortem` · Mức: SEV2 · Trạng thái: đã review · Không đổ lỗi cho cá nhân (blameless)

## Tóm tắt

Bản 1.3.0 tăng số kết nối tối đa mỗi pod từ 5 lên 20. Khi đợt khuyến mãi làm HPA tăng lên 6 pod,
tổng nhu cầu 120 kết nối vượt giới hạn khoảng 80 của RDS db.t4g.micro. Pod không lấy được kết nối
trả 5xx trong 24 phút. Khắc phục bằng cách revert cấu hình qua GitOps.

## Ảnh hưởng

| Chỉ số | Giá trị |
|--------|---------|
| Thời gian ảnh hưởng | 07:21 - 07:45 UTC (24 phút) |
| Tỷ lệ lỗi trung bình | khoảng 30% request |
| Error budget availability tiêu tốn | khoảng 3.3% budget 30 ngày (0.30 x 24 phút / (0.005 x 43 200 phút)) |
| Budget còn lại sau sự cố | khoảng 96% (giả sử trước đó chưa tiêu) → chính sách: phát hành bình thường |
| Mất dữ liệu | Không (đơn lỗi không được ghi; người dùng nhận lỗi và thử lại) |

## Dòng thời gian (UTC, kèm nguồn)

| Giờ | Sự kiện | Nguồn |
|-----|---------|-------|
| 07:02 | Argo CD đồng bộ release 1.3.0 (DB_POOL_MAX 5 → 20) | `argocd app history` |
| 07:15 | Bắt đầu đợt khuyến mãi, traffic tăng 3 lần | dashboard RED |
| 07:17 | HPA 2 → 4 pod | `kubectl get events` |
| 07:21 | HPA 4 → 6 pod; DatabaseConnections chạm trần; 5xx bắt đầu | CloudWatch RDS, Prometheus |
| 07:26 | `DemoShopAvailabilityBudgetBurnFast` page vào #shop-oncall | Alertmanager |
| 07:29 | Người trực xác nhận | Slack |
| 07:33 | incident-commander: SEV2, giả thuyết H1 | nhật ký sự cố |
| 07:38 | Merge revert | GitHub |
| 07:41 | Argo CD đồng bộ xong | `argocd app history` |
| 07:45 | 5xx về dưới mục tiêu | Prometheus |
| 08:00 | Giải trừ | nhật ký sự cố |

Thời gian phát hiện 5 phút · xác nhận 8 phút · giảm thiểu 24 phút · kết thúc 39 phút.

## Nguyên nhân và yếu tố góp phần

**Nguyên nhân trực tiếp:** số pod tối đa x kết nối mỗi pod (6 x 20) vượt `max_connections` của RDS.

**Năm lần hỏi "tại sao":**
1. Tại sao 5xx? Pod không lấy được kết nối DB trong 2 giây (`PoolTimeout`).
2. Tại sao không lấy được? RDS từ chối kết nối mới khi đã đủ khoảng 80.
3. Tại sao vượt 80? Bản 1.3.0 tăng pool lên 20 và HPA cho phép tới 6 pod.
4. Tại sao thay đổi đó qua được review? Giới hạn "pod x pool < max_connections" chỉ nằm trong comment của `hpa.yaml`, không có kiểm tra tự động.
5. Tại sao không phát hiện trước khi người dùng bị ảnh hưởng? Không có cảnh báo trên `DatabaseConnections`, và dev chưa từng chạy tải với 6 pod.

**Yếu tố góp phần:**
- Phát hiện: chỉ có cảnh báo triệu chứng (burn rate), không có cảnh báo nguyên nhân sớm cho tài nguyên có giới hạn cứng.
- Quy trình thay đổi: thay đổi "chỉ là cấu hình" không đi qua review năng lực.
- Năng lực: chưa có load test cho kịch bản HPA ở max.

**Điều tốt:** cảnh báo burn-rate page đúng sau 5 phút; rollback bằng `git revert` mất 3 phút để có hiệu lực; runbook có sẵn dòng "too many connections".
**May mắn:** sự cố xảy ra ở dev, và đợt khuyến mãi chỉ kéo dài 30 phút.

## Việc cần làm

| # | Việc | Loại | Agent / nhóm phụ trách | Tiêu chí nghiệm thu | Hạn |
|---|------|------|------------------------|---------------------|-----|
| 1 | Thêm CloudWatch alarm `DatabaseConnections > 70% max` cho RDS bằng Terraform, gửi SNS → ticket | Phát hiện | iac-engineer (workflow infra-change) | Alarm có trong plan; thử bằng cách hạ ngưỡng ở dev và thấy ticket | 2026-12-17 |
| 2 | Kiểm tra tự động trong CI: `maxReplicas x DB_POOL_MAX <= 60` cho mọi overlay | Ngăn ngừa | developer-platform-engineer, cicd-engineer | PR vi phạm bị CI chặn; có test cho trường hợp vi phạm | 2026-12-24 |
| 3 | Đánh giá RDS Proxy hoặc PgBouncer để gom kết nối, viết ADR-003 (đã làm qua `iac-multi-review`: [ADR-003](../../architecture/adr-003-db-connection-pooling.md)) | Ngăn ngừa | cloud-architect | ADR có so sánh chi phí và độ trễ | 2027-01-07 |
| 4 | Load test kịch bản HPA ở max (6 pod) trước mỗi release đổi pool / replicas | Năng lực | sre-engineer (skill capacity-load-testing) | Kịch bản k6 trong repo, chạy được trên dev | 2027-01-07 |
| 5 | Thêm metric `db_pool_wait_seconds` và cảnh báo ticket khi p95 > 500 ms | Phát hiện | sre-engineer | Rule có unit test | 2026-12-24 |
| 6 | Thay đổi có chạm `DB_POOL_MAX`, `maxReplicas`, `instance_class` của RDS phải ghi "ảnh hưởng năng lực" trong PR | Quy trình | change-gatekeeper | Mẫu PR cập nhật; gatekeeper trả NEEDS_CONTEXT nếu thiếu | 2026-12-17 |

## Bài học

Giới hạn cứng giữa hai hệ thống (pod và database) phải được **kiểm tra bằng máy**, không chỉ ghi bằng chữ.
