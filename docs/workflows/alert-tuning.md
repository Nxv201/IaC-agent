# Workflow giảm cảnh báo ồn (alert-tuning)

Dùng mỗi 2–4 tuần, hoặc khi người trực bị gọi quá nhiều. Nền tảng lý thuyết:
[Thiết kế cảnh báo và on-call](../concepts/alerting-oncall.md).

```text
1 Thu thập → 2 Phân loại → 3 Đề xuất sửa → 4 Kiểm thử → 5 Kiểm tra an toàn → 6 Duyệt → 7 Báo cáo
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Danh sách cảnh báo trong Git, lịch sử kêu 30 ngày, silence đang bật, dữ liệu từ PagerDuty nếu bạn đưa | sre-engineer | Quyết định dựa trên số liệu, không dựa trên cảm giác "hình như ồn" |
| 2 | Xếp loại: có ích, ồn, trùng, sai mức, chết | sre-engineer | Mỗi loại có cách xử lý riêng |
| 3 | Đổi `for`, đổi ngưỡng, chuyển sang burn rate, thêm inhibit, hạ mức, viết runbook còn thiếu | sre-engineer | Sửa ở code, không tắt bằng silence vĩnh viễn |
| 4 | Chạy lại dữ liệu cũ: khoảng ồn thì không kêu, sự cố thật thì vẫn kêu | sre-engineer | Giảm ồn mà không bỏ lỡ sự cố |
| 5 | Cảnh báo sắp xóa có từng là tín hiệu đầu tiên của sự cố nào trong 90 ngày không | incident-commander | Tránh tạo "điểm mù" |
| 6 | Duyệt | change-gatekeeper | Như mọi thay đổi |
| 7 | Bảng trước/sau và số lần bị gọi dự kiến mỗi ca | platform-lead | Thấy rõ hiệu quả |

Agent **không** tự tắt hay xóa cảnh báo trên hệ thống thật; mọi thay đổi đi qua PR, còn lệnh gỡ
silence nằm trong `commands_for_human`.

## Ví dụ

```text
Chạy workflow alert-tuning cho đội payments, 30 ngày gần nhất.
File export PagerDuty: exports/pagerduty-nov.csv
```
