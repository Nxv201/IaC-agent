# Workflow postmortem

Dùng sau sự cố lớn (SEV1/SEV2), sự cố tiêu hơn 20% error budget, mất dữ liệu hoặc sự cố bảo mật.
Thường chạy tiếp sau [incident-response](incident-response.md). Nền tảng lý thuyết:
[Xử lý sự cố](../concepts/incident-response.md) và [Thiết kế cảnh báo và on-call](../concepts/alerting-oncall.md).

```text
1 Thu thập → 2 Dòng thời gian → 3 Tác động → 4 Phân tích → 5 Việc cần làm → 6 Duyệt → 7 Theo dõi
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Lịch sử chat sự cố, cảnh báo, deploy, PR, CloudTrail (chỉ đọc) | incident-commander | Trí nhớ sai lệch rất nhanh, phải dựa vào nguồn |
| 2 | Dòng thời gian theo giờ UTC, mỗi dòng có nguồn; tính thời gian phát hiện, phản ứng, khắc phục | incident-commander | "Phát hiện sau 25 phút" là bài học quan trọng không kém nguyên nhân |
| 3 | Bao nhiêu người dùng, bao lâu, tiêu bao nhiêu error budget | sre-engineer | Đo mức nghiêm trọng bằng con số |
| 4 | Các yếu tố góp phần (quy trình thay đổi, phát hiện, năng lực, phụ thuộc, runbook), không đổ lỗi cá nhân | incident-commander, sre-engineer | Sự cố phức tạp hiếm khi có một nguyên nhân duy nhất |
| 5 | Việc cần làm cụ thể, kiểm chứng được, có người và hạn | sre-engineer | "Cẩn thận hơn" không phải việc cần làm |
| 6 | Kiểm tra tài liệu đủ và không đổ lỗi; bạn chủ trì buổi họp xem lại | change-gatekeeper, con người | |
| 7 | Danh sách ticket cần tạo và nhắc kiểm tra đã đóng chưa | platform-lead | Postmortem chỉ có giá trị khi việc cần làm được làm |

Workflow này chỉ đọc và viết tài liệu (mức L0).

## Ví dụ

```text
Chạy workflow postmortem cho sự cố checkout trả lỗi 502 từ 14:05 đến 14:50 UTC ngày 12/12.
Kênh sự cố: exports/inc-1212.txt
```
