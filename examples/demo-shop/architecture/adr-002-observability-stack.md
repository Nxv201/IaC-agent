# ADR-002: Ngăn xếp giám sát cho cluster demo-shop-dev

- Trạng thái: Đã chấp nhận
- Người đề xuất: cloud-architect cùng sre-engineer (workflow observability-setup, bước 2)

## Bối cảnh

Một cluster, một service, ước tính dưới 200 nghìn active series. Nhóm đã chọn Prometheus + Grafana
làm chuẩn (CloudWatch là phương án dự phòng). Chưa có công cụ trực (PagerDuty / Opsgenie); dùng Slack.

## Quyết định

| Hạng mục | Chọn | Phương án không chọn và lý do |
|----------|------|-------------------------------|
| Ngăn xếp | kube-prometheus-stack tự chạy trên EKS, cài bằng Argo CD | AMP + AMG: ít phải vận hành, giữ dữ liệu lâu, nhưng trả theo lượng ingest và user; đáng chọn khi có nhiều cluster |
| Giữ dữ liệu | 31 ngày, tối đa 40 GB trên EBS gp3 50 GB | 15 ngày: đĩa nhỏ hơn một nửa, nhưng không tính được SLO cửa sổ 30 ngày trên dashboard |
| Nguồn cảnh báo | Prometheus rules + Alertmanager, **duy nhất** | Grafana alerting song song: dễ trùng cảnh báo và khó biết rule nào thật |
| Người nhận | `page` → Slack #shop-oncall, `ticket` → Slack #shop-alerts | PagerDuty: đúng chuẩn trực, chưa có ở dev |
| Secret | Webhook Slack và mật khẩu Grafana trong Secrets Manager, qua External Secrets | Đặt trong values Helm: rò vào Git |
| Grafana | Không cho ẩn danh, admin từ Secret, dashboard nạp từ ConfigMap | Dashboard sửa tay trong UI: mất khi pod khởi động lại, không review được |

## Hệ quả

- Prometheus chạy trên chính cluster nó giám sát: cluster chết thì giám sát cũng chết. Dead man's switch
  (`Watchdog`) đang route về `null`; khi có công cụ trực, nối Watchdog sang dịch vụ heartbeat bên ngoài.
- Báo cáo error budget 30 ngày chỉ đúng khi Prometheus đã chạy đủ 30 ngày. Dữ liệu mất khi đĩa EBS hỏng;
  cần giữ lâu hoặc bền hơn thì thêm Thanos hoặc chuyển sang AMP.
