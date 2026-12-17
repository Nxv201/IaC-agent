# Bước 5: Sự cố và postmortem (workflow incident-response, postmortem)

Mục tiêu: luyện cách dùng agent khi có sự cố. Ưu tiên **khôi phục dịch vụ trước**, tìm nguyên nhân gốc sau,
và biến bài học thành việc cụ thể có người phụ trách.

Khái niệm nền: [Xử lý sự cố](../../../docs/concepts/incident-response.md) ·
workflow: [incident-response](../../../docs/workflows/incident-response.md), [postmortem](../../../docs/workflows/postmortem.md).

## Kịch bản giả lập

Bản 1.3.0 của demo-shop đổi `DB_POOL_MAX` từ 5 lên 20 trong [deployment.yaml](../gitops/apps/demo-shop/base/deployment.yaml)
"để tăng throughput". 20 phút sau, đợt khuyến mãi làm HPA tăng lên 6 pod, và Slack #shop-oncall nhận:

```text
[FIRING] DemoShopAvailabilityBudgetBurnFast
demo-shop đang đốt error budget availability rất nhanh
Runbook: .../observability/runbooks/demo-shop/slo-burn.md
```

## Phần A: incident-response

### Gõ gì

```text
Chạy workflow incident-response. Môi trường: dev.
Từ 14:21 (giờ Việt Nam) cảnh báo DemoShopAvailabilityBudgetBurnFast đang firing.
Dashboard cho thấy khoảng 30% request trả 5xx ở mọi route, p99 lên 2 giây.
Log pod có "PoolTimeout" và "remaining connection slots are reserved".
```

### Agent trả về (mẫu, rút gọn)

Toàn bộ nhật ký: [incidents/2026-12-10-db-connection-exhaustion/incident-log.md](../incidents/2026-12-10-db-connection-exhaustion/incident-log.md).

```text
status: NEEDS_APPROVAL
Mức độ: SEV2 (bằng chứng: 31% lỗi 5xx, mọi route, không mất dữ liệu)
Thay đổi gần nhất: 14:02 Argo CD sync release 1.3.0 (DB_POOL_MAX 5 → 20); 14:17-14:21 HPA 2 → 6 pod.
Giả thuyết H1 (tin cậy cao): 6 x 20 = 120 kết nối > max_connections khoảng 80 của db.t4g.micro.

Phương án (đảo ngược được nhất trước):
  A. git revert commit 1.3.0                 rủi ro thấp, đảo ngược được   ← đề xuất
  B. giảm HPA maxReplicas về 3               rủi ro thiếu CPU khi tải cao
  C. tăng max_connections của RDS            không khuyến nghị: RAM 1 GB

commands_for_human:
# dev. Lưu bằng chứng trước (ảnh dashboard, log 14:15-14:30).
git revert a1b2c3d
# mở PR, merge; Argo CD tự đồng bộ trong khoảng 3 phút
```

Bạn chạy phương án A, rồi báo lại cho agent: `Đã merge revert lúc 14:38.` Agent xác minh **bằng metric**,
không phải bằng việc lệnh chạy thành công:

```text
Giai đoạn 5 VERIFY: 14:45 tỷ lệ 5xx 0.3% (dưới mục tiêu 0.5%), DatabaseConnections 31.
Ổn định 15 phút lúc 15:00 → giải trừ. SEV2 → bắt buộc postmortem.
```

### Vì sao như vậy

- **Agent không chạy lệnh giảm thiểu** (`max_permission_level: L0` của workflow). Lúc có sự cố là lúc dễ chạy nhầm nhất; con người giữ tay trên nút.
- **Hỏi "cái gì vừa thay đổi" trước khi đào sâu.** Phần lớn sự cố đến từ một thay đổi gần đây; với GitOps, lịch sử thay đổi nằm sẵn trong Git và Argo CD.
- **Phương án đảo ngược được đi trước.** Revert trả về trạng thái đã biết là tốt; sửa tiếp trong lúc cháy (tăng `max_connections`) có thể tạo sự cố thứ hai.
- **Cập nhật trạng thái theo mốc giờ**, kể cả khi chưa có gì mới, để người khác không phải hỏi.

## Phần B: postmortem

### Gõ gì

```text
Chạy workflow postmortem cho sự cố INC-2026-12-10 (SEV2), khoảng thời gian 14:00-15:00 giờ Việt Nam.
Nhật ký ở incidents/2026-12-10-db-connection-exhaustion/incident-log.md.
SLO ở observability/slo/demo-shop-slo.md.
```

### Agent trả về

Bản đầy đủ: [postmortem.md](../incidents/2026-12-10-db-connection-exhaustion/postmortem.md). Những điểm cần để ý khi đọc:

| Phần | Agent làm gì | Vì sao |
|------|--------------|--------|
| Ảnh hưởng | Quy ra **% error budget** (khoảng 3.3%) thay vì chỉ "24 phút" | Nối sự cố với SLO và chính sách: còn 96% budget nên vẫn phát hành bình thường |
| Dòng thời gian | Mỗi dòng có **nguồn** (Argo CD, CloudWatch, Alertmanager) | Gate của workflow: không có nguồn thì không vào timeline |
| Năm lần "tại sao" | Dừng ở **hệ thống** (không có kiểm tra tự động), không dừng ở người | Blameless: sửa hệ thống để người sau không mắc lại |
| Việc cần làm | Mỗi việc có agent phụ trách, tiêu chí nghiệm thu, hạn | Việc mơ hồ ("cẩn thận hơn") không bao giờ xong |

Mỗi việc cần làm chạy tiếp bằng workflow tương ứng. Ví dụ việc số 1:

```text
Chạy workflow infra-change. Môi trường: dev.
Thêm CloudWatch alarm DatabaseConnections > 70% max_connections cho RDS demo-shop-dev,
gửi vào SNS topic mới demo-shop-dev-alerts. Code trong infra/terraform. (Từ postmortem INC-2026-12-10, việc #1)
```

Thế là vòng lặp khép lại: sự cố → postmortem → thay đổi hạ tầng qua `infra-change` → plan → review → bạn apply.

## Bạn đã học được gì

| Bước | Kỹ năng |
|------|---------|
| 1 | Cài agent theo dự án, đọc khung trả về chung (`status`, `blast_radius`, `commands_for_human`) |
| 2 | Từ mô tả tới Terraform + plan, đọc plan, review bảo mật và chi phí, apply đúng plan file |
| 3 | Manifest đủ chuẩn production, GitOps với Argo CD, rollback bằng `git revert` |
| 4 | SLO, burn-rate alert có unit test, dashboard, runbook |
| 5 | Xử lý sự cố có cấu trúc, postmortem blameless, biến bài học thành thay đổi |

Muốn thử tiếp: chạy `iac-agent:workflow:cost-audit`, `security-review` hoặc `drift-detection` trên chính demo này.
