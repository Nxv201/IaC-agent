# Runbook: demo-shop đốt error budget

Cảnh báo: `DemoShopAvailabilityBudgetBurnFast|Slow`, `DemoShopLatencyBudgetBurnFast|Slow`
Owner: team-shop · Dashboard: "demo-shop: SLO và RED" trong Grafana

## 1. Xác nhận ảnh hưởng (2 phút)

```promql
# Tỷ lệ 5xx 5 phút gần nhất, theo route
sum by (route) (rate(http_requests_total{service="demo-shop",code=~"5.."}[5m]))
/ sum by (route) (rate(http_requests_total{service="demo-shop"}[5m]))
```

Chỉ một route lỗi hay tất cả? Tất cả thường là phụ thuộc chung (database, DNS, node).

## 2. Có gì vừa thay đổi? (3 phút)

```bash
# Lịch sử đồng bộ của Argo CD (chỉ đọc)
argocd app history demo-shop-dev
# Commit gần đây vào thư mục GitOps của service
git log --since="2 hours ago" --oneline -- examples/demo-shop/gitops/apps/demo-shop
kubectl -n demo-shop get pods -o wide
kubectl -n demo-shop get hpa demo-shop
```

## 3. Nguyên nhân thường gặp

| Dấu hiệu | Kiểm tra | Giảm thiểu (con người chạy) |
|----------|----------|------------------------------|
| Lỗi bắt đầu ngay sau một lần sync | `argocd app history`, diff commit | `git revert <commit>` rồi merge; Argo CD đồng bộ lại |
| Log có `too many connections` / `PoolTimeout` | Số pod x `DB_POOL_MAX` so với `max_connections` của RDS; CloudWatch `DatabaseConnections` | Giảm `maxReplicas` hoặc `DB_POOL_MAX` qua commit; không tăng `max_connections` khi chưa xem RAM |
| `/readyz` lỗi trên mọi pod | RDS có đang failover / bảo trì? (AWS Health, RDS events) | Chờ failover; thông báo trạng thái |
| p99 tăng, không có 5xx | CPU throttling, HPA đã ở max? | Tăng `maxReplicas` nếu DB còn chỗ kết nối |

## 4. Xác minh

Burn rate 5 phút về dưới 1 và dashboard ổn định trong 15 phút. Ghi lại thời điểm vào nhật ký sự cố.

## 5. Sau sự cố

Ảnh hưởng lớn (page) → chạy workflow `postmortem`.
