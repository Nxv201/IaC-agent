# Giám sát với Prometheus và Grafana

## Bức tranh tổng thể

```text
Ứng dụng / node / Kubernetes ──(lộ /metrics)──► Prometheus ──(rule)──► Alertmanager ──► Slack, PagerDuty
                                                   │
                                                   └──(truy vấn PromQL)──► Grafana (dashboard)
```

| Thành phần | Làm gì | Ví von |
|------------|--------|--------|
| **Exporter / thư viện metrics** | Ứng dụng tự đếm (số request, số lỗi, thời gian xử lý) và lộ ra ở đường dẫn `/metrics` | Đồng hồ đo điện ở mỗi nhà |
| **Prometheus** | Cứ 15–30 giây đi "đọc đồng hồ" (scrape) và lưu thành chuỗi số theo thời gian | Người đi ghi số điện, lưu vào sổ |
| **PromQL** | Ngôn ngữ hỏi dữ liệu: "tỉ lệ lỗi 5 phút qua là bao nhiêu?" | Câu hỏi bạn đặt cho cuốn sổ |
| **Rule** | Câu hỏi được Prometheus tự chạy liên tục: rule ghi lại (recording) hoặc rule cảnh báo (alerting) | Lịch kiểm tra định kỳ |
| **Alertmanager** | Nhận cảnh báo, gom nhóm, bỏ trùng, gửi đúng người | Tổng đài phân luồng cuộc gọi |
| **Grafana** | Vẽ dashboard từ PromQL | Bảng điều khiển trong buồng lái |

## Bốn loại metric

| Loại | Ví dụ | Cách đọc đúng |
|------|-------|---------------|
| Counter (chỉ tăng) | `http_requests_total` | Dùng `rate()` để ra "mỗi giây bao nhiêu"; con số thô không có ý nghĩa |
| Gauge (lên xuống) | Bộ nhớ đang dùng, độ dài hàng đợi | Đọc trực tiếp |
| Histogram | Thời gian xử lý request chia theo "xô" (bucket) | `histogram_quantile()` để ra p99 |
| Summary | Phân vị tính sẵn ở client | Không cộng gộp được giữa nhiều pod; nên dùng histogram |

## Vài câu PromQL đầu tiên

```promql
# Mỗi giây có bao nhiêu request vào service checkout?
sum(rate(http_requests_total{service="checkout"}[5m]))

# Tỉ lệ lỗi 5xx
sum(rate(http_requests_total{service="checkout",code=~"5.."}[5m]))
/ sum(rate(http_requests_total{service="checkout"}[5m]))

# 99% request nhanh hơn bao nhiêu giây? (p99)
histogram_quantile(0.99, sum by (le) (rate(http_server_request_duration_seconds_bucket{service="checkout"}[5m])))
```

Ba lỗi người mới hay gặp: đọc counter mà không `rate()`, lấy trung bình của các p99 (sai về toán), và đưa ID người dùng vào label khiến số chuỗi dữ liệu nổ tung (gọi là **cardinality** cao), làm Prometheus chậm và tốn tiền.

## Chạy ở đâu trên AWS

| Lựa chọn | Hợp khi |
|----------|---------|
| **kube-prometheus-stack** cài vào EKS bằng Helm qua GitOps | Một vài cluster, đội tự vận hành được |
| **Amazon Managed Service for Prometheus (AMP)** + **Amazon Managed Grafana (AMG)** | Nhiều cluster, cần lưu lâu, muốn ít việc vận hành |
| **CloudWatch** | Hệ thống rất nhỏ hoặc không dùng Kubernetes nhiều |

Quyết định này nằm ở bước 2 của workflow [observability-setup](../workflows/observability-setup.md).

## Mọi thứ là code

Rule cảnh báo, cấu hình Alertmanager và dashboard Grafana (dạng JSON) đều nằm trong Git và đi
qua review như code hạ tầng. Agent kiểm tra bằng `promtool` và `amtool` (chỉ đọc file, không
đổi hệ thống). Việc đưa lên hệ thống thật do Argo CD hoặc con người làm.

## Agent và skill liên quan

- Agent: `sre-engineer` (chính), `k8s-platform-engineer` (cài đặt trong cluster), `iac-engineer` (AMP/AMG bằng Terraform).
- Skill: `prometheus-promql`, `alertmanager-alerting`, `grafana-dashboards`. Xem [danh sách skill](../skills/README.md).
- Đọc tiếp: [Thiết kế cảnh báo và on-call](alerting-oncall.md), [SLI, SLO và error budget](slo-error-budget.md).
