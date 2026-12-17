# Workflow định nghĩa SLO (slo-definition)

Dùng cho từng service: đặt mục tiêu độ tin cậy và sinh cảnh báo burn rate, dashboard, runbook
dạng code. Nền tảng lý thuyết: [SLI, SLO và error budget](../concepts/slo-error-budget.md).

```text
1 Hiểu service → 2 Kiểm tra metric → 3 Đề xuất SLI/SLO → 4 Chủ service đồng ý
→ 5 Sinh code → 6 Kiểm thử → 7 Duyệt → 8 Bàn giao
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Người dùng là ai, 1–3 hành trình quan trọng (ví dụ "thanh toán") | sre-engineer | SLO phải đo điều người dùng cảm nhận |
| 2 | Đã có metric đếm request, mã lỗi, histogram độ trễ chưa; có 2–4 tuần dữ liệu chưa | sre-engineer, k8s-platform-engineer | Không có dữ liệu thì không đo được; thiếu thì tạo ticket và tạm dừng |
| 3 | SLI, mục tiêu dựa trên số liệu 28 ngày qua, chính sách error budget | sre-engineer | Mục tiêu đặt theo thực tế, không theo mong muốn |
| 4 | **Bạn hoặc chủ service đồng ý** mục tiêu và chính sách | con người | SLO là cam kết của đội, agent không tự quyết |
| 5 | Spec Sloth/Pyrra hoặc rule, cảnh báo burn rate, dashboard, runbook | sre-engineer | Sinh tự động ít sai hơn chép tay |
| 6 | `promtool test rules` với tình huống cháy nhanh và cháy chậm | sre-engineer | Chứng minh cảnh báo kêu đúng lúc |
| 7 | Duyệt | change-gatekeeper | Như mọi thay đổi |
| 8 | Link PR, bảng tóm tắt SLO, lịch xem lại (mỗi quý) | platform-lead | SLO cần được xem lại khi service thay đổi |

## Chính sách error budget là gì?

Thỏa thuận trước: còn nhiều budget thì cứ phát hành; còn ít thì ưu tiên sửa lỗi độ tin cậy;
hết budget thì dừng tính năng mới cho tới khi ổn định. Nhờ đó tranh luận "nhanh hay ổn định"
được quyết bằng con số thay vì cảm tính.

## Ví dụ

```text
Chạy workflow slo-definition cho service checkout. Chủ service: đội payments.
```
