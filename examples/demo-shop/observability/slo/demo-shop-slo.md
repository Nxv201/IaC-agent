# SLO: demo-shop

Owner: team-shop · Cửa sổ: 30 ngày cuốn chiếu · Xem lại: mỗi quý (lần tới 2027-03) · Trạng thái: owner đã đồng ý

| SLI | Định nghĩa (đo ở /metrics của ứng dụng) | Mục tiêu | Budget 30 ngày |
|-----|----------------------------------------|----------|----------------|
| Availability | request không trả 5xx / tổng request | 99.5% | 0.5% request (tương đương 3 giờ 36 phút sập hoàn toàn) |
| Latency | request xong dưới 300 ms / tổng request | 99% | 1% request |

**Loại trừ:** `/healthz`, `/readyz`, `/metrics` (không phải request của người dùng).

**Vì sao 99.5% chứ không phải 99.9%:** dev chạy RDS single-AZ và 1 NAT; một lần failover hoặc bảo trì RDS
có thể mất 5-10 phút. 99.9% chỉ cho 43 phút mỗi tháng, sẽ bị vỡ bởi chính kiến trúc đã chọn. prod với
Multi-AZ có thể đặt 99.9%.

**Giới hạn đo lường:** SLI đo ở ứng dụng, không thấy request bị lỗi ở ingress / load balancer trước khi tới pod.
Khi có ingress, nên đổi sang metric của ingress-nginx.

**Phụ thuộc:** RDS PostgreSQL single-AZ (không có SLA cho single-AZ), EKS control plane (SLA 99.95%).

## Chính sách error budget

| Budget còn lại | Hành động |
|----------------|-----------|
| > 50% | Phát hành bình thường |
| 25-50% | Thay đổi rủi ro cần thêm người review; ưu tiên ticket độ tin cậy |
| < 25% | Chỉ sửa lỗi độ tin cậy và thay đổi ít rủi ro |
| Hết | Dừng tính năng mới cho demo-shop tới khi budget hồi phục hoặc owner ký duyệt; bắt buộc postmortem |

## Cảnh báo (sinh tự động từ tài liệu này)

| Cảnh báo | Điều kiện | Mức | Đi đâu |
|----------|-----------|-----|--------|
| `DemoShopAvailabilityBudgetBurnFast` | burn rate > 14.4 trong 1h và 5m, hoặc > 6 trong 6h và 30m | page | #shop-oncall |
| `DemoShopAvailabilityBudgetBurnSlow` | burn rate > 1 trong 3 ngày và 6h | ticket | #shop-alerts |
| `DemoShopLatencyBudgetBurnFast` / `Slow` | như trên, cho SLI latency | page / ticket | như trên |

Rule: [prometheusrule-slo.yaml](../../gitops/apps/demo-shop/base/prometheusrule-slo.yaml) ·
Unit test: [demo-shop-slo.test.yaml](../tests/demo-shop-slo.test.yaml) ·
Dashboard: [demo-shop.json](../../gitops/platform/monitoring/dashboards/demo-shop.json) ·
Runbook: [slo-burn.md](../runbooks/demo-shop/slo-burn.md)
