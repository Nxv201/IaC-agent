# Nhật ký sự cố INC-2026-12-10: demo-shop trả 5xx (giả lập)

Workflow: `incident-response` · Chỉ huy: agent incident-commander (đề xuất), người trực team-shop (thực hiện)
Giờ ghi theo UTC, giờ Việt Nam (UTC+7) trong ngoặc.

## Giai đoạn 1: TRIAGE

```text
Bằng chứng:
  slo:sli_error:ratio_rate5m{service="demo-shop",slo="availability"} = 0.31  (31% request lỗi 5xx)
  Mọi route bị ảnh hưởng: /products 29%, /orders 34%
  p99 latency: 2.1 s (bình thường 120 ms)
Mức độ: SEV2 (một service chính lỗi một phần, không mất dữ liệu, chưa ảnh hưởng toàn bộ)
Bắt đầu: 07:21 UTC (14:21) theo điểm đầu tiên tỷ lệ 5xx vượt 1%
```

## Giai đoạn 2: WHAT CHANGED

```text
Thay đổi trong 2 giờ trước:
  07:02 UTC  Argo CD sync demo-shop-dev → commit a1b2c3d "release 1.3.0: tăng DB_POOL_MAX 5 → 20 để tăng throughput"
  07:17-07:21 HPA demo-shop: 2 → 4 → 6 pod (CPU cao do đợt khuyến mãi lúc 07:15)
  Terraform / CloudTrail ghi: không có
  AWS Health: không có sự kiện RDS

Giả thuyết:
  H1 (tin cậy cao): 6 pod x 20 kết nối = 120 > max_connections của db.t4g.micro (khoảng 80).
      Pod mới không lấy được kết nối → PoolTimeout → 5xx và /readyz lỗi chập chờn.
      Bằng chứng: log "FATAL: remaining connection slots are reserved", CloudWatch DatabaseConnections
      chạm trần lúc 07:21, trùng thời điểm HPA lên 6 pod.
  H2 (thấp): RDS quá tải CPU. Bằng chứng chống: CPUUtilization của RDS 35%.
```

## Giai đoạn 3: SECURITY CHECK

Bỏ qua: không có dấu hiệu bị xâm nhập (không có IAM lạ, không có lưu lượng ra bất thường).

## Giai đoạn 4: MITIGATE

```text
Phương án, đảo ngược được nhất trước:
  A. Revert commit a1b2c3d (DB_POOL_MAX về 5). Hiệu quả: 6 x 5 = 30 kết nối. Rủi ro thấp. Đảo ngược được: có.
  B. Tạm giảm HPA maxReplicas về 3 (3 x 20 = 60). Rủi ro: thiếu CPU khi khuyến mãi. Đảo ngược được: có.
  C. Tăng max_connections của RDS. KHÔNG khuyến nghị: db.t4g.micro chỉ có 1 GB RAM, dễ thành OOM.

Đề xuất: A.

commands_for_human:
# dev, repo IaC-agent. Lưu bằng chứng trước: chụp dashboard, xuất log 07:15-07:30.
git revert a1b2c3d -m "revert: DB_POOL_MAX về 5 (INC-2026-12-10)"
git push origin HEAD:revert-pool-size   # mở PR, merge; Argo CD tự đồng bộ
```

Người trực chọn A, merge lúc 07:38 UTC (14:38).

## Giai đoạn 5: VERIFY

```text
07:41  Argo CD sync xong, pod mới chạy với DB_POOL_MAX=5
07:45  Tỷ lệ 5xx 5 phút: 0.3% (dưới mục tiêu 0.5%); DatabaseConnections: 31
08:00  Ổn định 15 phút → giải trừ. Cảnh báo DemoShopAvailabilityBudgetBurnFast tự resolved lúc 07:52.
```

## Cập nhật trạng thái (agent soạn, người trực gửi)

- 07:33 UTC: "demo-shop lỗi khoảng 30% request từ 14:21. Đã xác định nghi vấn liên quan bản 1.3.0, đang khắc phục. Cập nhật tiếp lúc 14:50."
- 07:50 UTC: "Đã khắc phục lúc 14:45 bằng cách quay lại cấu hình trước. Đang theo dõi."
- 08:00 UTC: "Sự cố đã kết thúc. Postmortem sẽ có trong 2 ngày làm việc."

## Giai đoạn 6: chuyển sang workflow postmortem (bắt buộc với SEV2)

→ [postmortem.md](postmortem.md)
