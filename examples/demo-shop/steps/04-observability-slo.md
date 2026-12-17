# Bước 4: Giám sát và SLO (workflow observability-setup, slo-definition)

Mục tiêu: có Prometheus, Alertmanager, Grafana dưới dạng GitOps, một SLO cho demo-shop được owner đồng ý,
cảnh báo burn-rate có unit test, dashboard và runbook.

Khái niệm nền: [Prometheus và Grafana](../../../docs/concepts/prometheus-grafana.md),
[SLI, SLO và error budget](../../../docs/concepts/slo-error-budget.md),
[Cảnh báo và trực](../../../docs/concepts/alerting-oncall.md).

## Phần A: observability-setup

### Gõ gì

```text
Chạy workflow observability-setup. Môi trường: dev. Phạm vi: cluster demo-shop-dev.
Dùng Prometheus + Grafana tự chạy trên EKS, cài bằng Argo CD. Cần đủ dữ liệu cho SLO 30 ngày.
Cảnh báo gửi Slack: page vào #shop-oncall, ticket vào #shop-alerts. Chưa có PagerDuty.
Webhook và mật khẩu Grafana phải nằm trong Secrets Manager.
```

### Agent trả về (mẫu, rút gọn)

```text
Giai đoạn 2 (cloud-architect + sre-engineer): chọn kube-prometheus-stack tự chạy → ADR-002.
Giai đoạn 3 (k8s-platform-engineer):
  gitops/argocd/app-kube-prometheus-stack.yaml      chart ghim version, values từ Git
  gitops/platform/monitoring/values-kube-prometheus-stack.yaml
  gitops/platform/monitoring/externalsecrets.yaml   webhook Slack, admin Grafana
  gitops/argocd/app-external-secrets.yaml, gitops/platform/external-secrets/
Giai đoạn 3 (iac-engineer): 2 "vỏ" secret demo-shop/dev/alertmanager và demo-shop/dev/grafana,
  quyền đọc cho External Secrets qua Pod Identity → đã có trong plan bước 2 (63 tài nguyên).
Giai đoạn 4 (sre-engineer): dùng bộ rule mặc định của chart (TargetDown, KubePodCrashLooping,
  NodeFilesystemSpaceFillingUp, KubePersistentVolumeFillingUp, PrometheusRuleFailures,
  AlertmanagerFailedToSendAlerts...), tắt rule control plane mà EKS không cho cào.
  Routing: page / ticket, inhibition khi node NotReady, Watchdog → null.
  amtool check-config: SUCCESS; route test: page→shop-page, ticket→shop-ticket, Watchdog→null.
Giai đoạn 5:
  cloud-security-engineer: PASS (Grafana không ẩn danh, webhook từ Secret, không có endpoint public)
  finops-analyst: +~5 USD/tháng (EBS 50 GB) + ~0.4 vCPU / 1.5 GB RAM trên node có sẵn.
Giai đoạn 6 (change-gatekeeper): PASS (dev). Version chart trong Application là ví dụ: phải thay bằng bản
  mới nhất đã kiểm tra trước khi sync.

commands_for_human:
# dev: nhập giá trị secret (không đi qua chat, không vào Git)
aws secretsmanager put-secret-value --secret-id demo-shop/dev/alertmanager \
  --secret-string file://alertmanager-secret.json   # {"slack_oncall_webhook": "...", "slack_alerts_webhook": "..."}
aws secretsmanager put-secret-value --secret-id demo-shop/dev/grafana \
  --secret-string file://grafana-secret.json        # {"admin_user": "...", "admin_password": "..."}
# Đăng ký các Application
kubectl apply -f gitops/argocd/app-external-secrets.yaml -f gitops/argocd/app-kube-prometheus-stack.yaml \
  -f gitops/argocd/app-platform-monitoring.yaml
Xác minh: target demo-shop ở trạng thái up trong Prometheus; gửi thử một cảnh báo tới Slack.
Bước tiếp: chạy slo-definition cho demo-shop.
```

## Phần B: slo-definition

### Gõ gì

```text
Chạy workflow slo-definition cho service demo-shop. Owner: team-shop.
Hành trình quan trọng: xem sản phẩm (GET /products) và đặt hàng (POST /orders).
Metric có sẵn: http_requests_total{route,method,code} và histogram http_request_duration_seconds.
Cửa sổ 30 ngày.
```

### Agent trả về (mẫu, rút gọn)

```text
Giai đoạn 2 (kiểm tra telemetry):
  [OK] counter có nhãn code → tính được availability
  [OK] histogram có bucket le="0.3" → tính được latency 300 ms
  [GAP] chưa có 2-4 tuần lịch sử (service mới) → mục tiêu tạm, xem lại sau 30 ngày

Giai đoạn 3 (đề xuất):
  Availability 99.5% (không phải 99.9%: RDS single-AZ ở dev có thể mất 5-10 phút mỗi lần bảo trì)
  Latency 99% dưới 300 ms
  Loại trừ /healthz, /readyz, /metrics

Giai đoạn 4: DỪNG, chờ owner đồng ý mục tiêu và chính sách error budget.
```

Đến đây workflow **dừng thật**: agent không tự chốt SLO thay bạn. Bạn trả lời, ví dụ
`Owner đồng ý 99.5% và 99%, chính sách error budget theo bảng mặc định.`, và agent đi tiếp:

```text
Giai đoạn 5 (sinh code):
  gitops/apps/demo-shop/base/prometheusrule-slo.yaml  10 recording rule (5 cửa sổ x 2 SLI) + 4 alert
  gitops/platform/monitoring/dashboards/demo-shop.json  hàng SLO + hàng RED
  observability/slo/demo-shop-slo.md                   tài liệu SLO + chính sách
  observability/runbooks/demo-shop/slo-burn.md         runbook gắn vào runbook_url
Giai đoạn 6 (kiểm tra):
  promtool check rules: SUCCESS: 14 rules found
  promtool test rules (4 case): khỏe → im lặng; đốt nhanh 10% → page; đốt chậm 0.8% trong 3 ngày → chỉ ticket;
                                health check lỗi → không tính
  amtool route test: severity=page → shop-page
Giai đoạn 7 (change-gatekeeper): PASS.
```

### File sinh ra

- [observability/slo/demo-shop-slo.md](../observability/slo/demo-shop-slo.md): đọc file này trước, nó giải thích mọi con số.
- [prometheusrule-slo.yaml](../gitops/apps/demo-shop/base/prometheusrule-slo.yaml): recording rule và alert.
- [demo-shop-slo.test.yaml](../observability/tests/demo-shop-slo.test.yaml): unit test cho alert.
- [values-kube-prometheus-stack.yaml](../gitops/platform/monitoring/values-kube-prometheus-stack.yaml): Prometheus, Alertmanager, Grafana.
- [demo-shop.json](../gitops/platform/monitoring/dashboards/demo-shop.json): dashboard.
- [slo-burn.md](../observability/runbooks/demo-shop/slo-burn.md): runbook.

Chạy lại kiểm tra: `bash scripts/check-all.sh` (phần 3 và 4).

## Vì sao như vậy

- **Cảnh báo theo burn rate, không theo ngưỡng 5xx cố định.** "5xx > 5% trong 5 phút" vừa ồn (đợt lỗi ngắn vẫn page) vừa chậm với lỗi rỉ rả. Burn rate hỏi: "với tốc độ này, bao lâu nữa hết budget?". Page khi hết trong vài ngày, ticket khi hết trước cuối tháng.
- **Hai cửa sổ cho mỗi điều kiện** (1h và 5m): cửa sổ dài chứng minh vấn đề đủ lớn, cửa sổ ngắn chứng minh nó vẫn đang xảy ra, nên cảnh báo tự tắt nhanh sau khi sửa.
- **Unit test cho cảnh báo.** Một rule sai cú pháp thì Prometheus báo; một rule đúng cú pháp nhưng sai logic thì chỉ phát hiện khi có sự cố thật, tức là quá muộn.
- **Một nguồn cảnh báo.** Prometheus rule là nơi duy nhất; Grafana chỉ để xem.

Tiếp theo: [Bước 5: Sự cố và postmortem](05-su-co-va-postmortem.md).
