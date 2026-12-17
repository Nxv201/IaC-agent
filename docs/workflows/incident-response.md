# Workflow xử lý sự cố (incident-response)

Dùng khi có cảnh báo hoặc người dùng báo lỗi. Nền tảng lý thuyết: [Xử lý sự cố](../concepts/incident-response.md).

```text
1 Phân loại → 2 Vừa có gì thay đổi → 3 Kiểm tra bảo mật (nếu cần) → 4 Giảm thiểu
→ 5 Xác minh → 6 Postmortem → 7 Việc cần làm tiếp
(Cập nhật trạng thái chạy song song suốt quá trình)
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Xác nhận ảnh hưởng bằng số liệu, đặt mức SEV1-4, bắt đầu dòng thời gian | incident-commander | Mức độ quyết định tốc độ và ai cần được báo |
| 2 | Tìm thay đổi gần nhất: deploy, Argo CD, Terraform, CloudTrail, AWS Health | incident-commander | Phần lớn sự cố đến ngay sau một thay đổi; đây là cách nhanh nhất để tìm thủ phạm |
| 3 | Nếu có dấu hiệu bị tấn công: phân loại, giữ bằng chứng | secops-engineer | Sự cố bảo mật cần xử lý khác: không xóa bừa, coi là SEV1 cho tới khi loại trừ |
| 4 | Đề xuất 1-3 cách giảm thiểu, ưu tiên cách đảo ngược được; **bạn chạy** | incident-commander → bạn | Khôi phục dịch vụ trước, tìm nguyên nhân gốc sau |
| 5 | Xác nhận phục hồi bằng metric | incident-commander, sre-engineer | "Lệnh chạy thành công" chưa có nghĩa là người dùng đã ổn |
| 6 | Viết postmortem không đổ lỗi | incident-commander | Biến sự cố thành bài học cho hệ thống, không phải cho cá nhân |
| 7 | Giao việc tiếp theo: cảnh báo, SLO, runbook, sửa gốc | sre-engineer và các agent xây dựng | Không có bước này, sự cố sẽ lặp lại |

## Điểm cần nhớ

- Agent **không bao giờ tự chạy** biện pháp giảm thiểu. Mỗi đề xuất có lệnh chính xác, mục tiêu, tác dụng dự kiến, rủi ro, có đảo ngược được không, và cần lưu bằng chứng gì trước.
- Nếu bước 5 cho thấy chưa phục hồi, quay lại bước 2 với bằng chứng mới.
- Các bản sửa gốc ở bước 7 đều đi qua workflow [infra-change](infra-change.md).

## Ví dụ

```text
Chạy workflow incident-response. Môi trường: prod.
Từ 14:05 giờ Việt Nam, p95 latency của checkout-api tăng từ 200 ms lên 3 giây.
```

Điều bạn nhận được: SEV2; dòng thời gian cho thấy một lần sync Argo CD lúc 14:02 đổi giới
hạn CPU; đề xuất số 1 là revert commit đó trong repo GitOps (đảo ngược được); sau khi bạn
revert và latency trở lại bình thường, một bản nháp postmortem và việc cho sre-engineer
(thêm cảnh báo throttling CPU).
