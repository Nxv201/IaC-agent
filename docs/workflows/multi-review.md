# Workflow đánh giá đa chiều (multi-review)

Dùng khi có **nhiều cách làm** và cần chọn cách tốt nhất với nguồn lực cụ thể của bạn:
chọn dịch vụ, chọn kiến trúc, chọn công cụ, hoặc trước một thay đổi lớn khó đảo ngược.

```text
1 Đóng khung → 2 Phương án → 3 Đánh giá song song, độc lập → 4 Phản biện chéo → 5 Tổng hợp → 6 Bạn quyết
```

Lý thuyết đằng sau: [Các agent phối hợp thế nào](../concepts/multi-agent-collaboration.md).
Định nghĩa cho agent: [`skills/iac-multi-review/SKILL.md`](../../skills/iac-multi-review/SKILL.md).

## Từng bước và lý do

| # | Bước | Agent | Vì sao |
|---|------|-------|--------|
| 1 | Viết câu hỏi quyết định, ràng buộc **cứng** (ngân sách tối đa, luật, hạn) và **mềm** (đội, SLO, khẩu vị rủi ro, tăng trưởng), giả định | platform-lead | "Tốt nhất" chỉ có nghĩa khi biết ràng buộc. Thứ chưa biết được ghi là giả định, không bịa |
| 2 | 2-4 phương án thật, luôn cân nhắc "giữ nguyên / làm tối thiểu" | cloud-architect | Không có phương án thay thế thì không có quyết định, chỉ có phê duyệt |
| 3 | 3-6 chuyên gia chấm cùng các phương án, mỗi người một mặt, **không thấy ý nhau** | security, finops, sre, vận hành, triển khai… (song song) | Ý kiến độc lập tránh hiệu ứng "neo" và bầy đàn |
| 4 | Chỗ bất đồng: đưa lập luận bên kia cho từng bên; giữ hoặc sửa, kèm bằng chứng; một agent phản biện phương án dẫn đầu | các agent liên quan | Bất đồng là thông tin quý; điều kiện để hai bên cùng chấp nhận thường là giải pháp tốt nhất |
| 5 | Loại phương án vi phạm ràng buộc cứng, đặt trọng số, dựng ma trận, kiểm tra độ nhạy, viết ADR | platform-lead / cloud-architect | Minh bạch: bạn thấy vì sao phương án thắng, và nó thắng sát nút hay áp đảo |
| 6 | Chọn phương án; phương án được chọn đi tiếp qua `iac-infra-change` | **Bạn** | Đánh giá chỉ là khuyến nghị; xây dựng vẫn qua plan, review và cổng như mọi thay đổi |

## Trọng số mặc định

| Hồ sơ ràng buộc | Bảo mật | Độ tin cậy | Chi phí | Vận hành | Triển khai | Kiến trúc |
|-----------------|---------|------------|---------|----------|------------|-----------|
| Đội nhỏ, ngân sách chặt, dev/test | 20 | 15 | 25 | 25 | 10 | 5 |
| Production, có SLO với khách hàng | 25 | 30 | 10 | 20 | 10 | 5 |
| Dữ liệu được quản lý chặt | 35 | 20 | 10 | 15 | 10 | 10 |

Agent sẽ chỉnh theo ràng buộc của bạn và ghi lý do; bạn sửa lại được.

## Ví dụ gọi

```text
/iac-multi-review Môi trường: prod.
Chọn cách chạy hàng đợi xử lý đơn hàng: SQS + Lambda, SQS + worker trên EKS, hay Kafka (MSK).
Ràng buộc: thêm tối đa 300 USD/tháng, đội 3 người chưa ai vận hành Kafka, 2 triệu message/ngày, SLO xử lý trong 1 phút.
```

Không nhớ lệnh cũng được: "Giúp tôi chọn giữa SQS + Lambda, worker trên EKS và Kafka…" đủ để Claude chọn workflow này.

## Khi nào không cần

Thay đổi chỉ có một cách hợp lý (thêm tag, tăng số node trong thiết kế có sẵn): dùng thẳng `iac-infra-change`.
