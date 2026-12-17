# Thiết kế cảnh báo và on-call

## Vấn đề: quá nhiều cảnh báo

Nếu điện thoại kêu 20 lần mỗi đêm mà hầu hết là báo động giả, người trực sẽ quen tay tắt đi,
và đến khi có sự cố thật thì không ai để ý. Hiện tượng này gọi là **alert fatigue** (mệt mỏi vì
cảnh báo). Thiết kế cảnh báo tốt là để **mỗi lần bị gọi dậy đều đáng**.

## Ba nguyên tắc

1. **Gọi người (page) chỉ khi người dùng đang hoặc sắp bị ảnh hưởng và cần người làm ngay.**
   Ví dụ: tỉ lệ lỗi cao, tiêu error budget quá nhanh, ổ đĩa đầy trong 4 giờ tới.
2. **Báo theo triệu chứng, không theo nguyên nhân.** "CPU 90%" chưa chắc là vấn đề; "5% request
   bị lỗi" chắc chắn là vấn đề.
3. **Mỗi cảnh báo có runbook.** Runbook là trang hướng dẫn "nhận cảnh báo này thì kiểm tra gì,
   xử lý thế nào", để người trực lúc 3 giờ sáng vẫn làm được.

## Mức độ

| Mức | Ý nghĩa | Gửi đi đâu |
|-----|---------|-----------|
| `page` | Phải xử lý ngay, kể cả nửa đêm | Hệ thống gọi điện on-call (PagerDuty, Opsgenie) |
| `ticket` | Cần sửa, nhưng trong giờ làm việc | Kênh chat của đội hoặc hàng đợi ticket |
| `info` | Chỉ để tham khảo | Dashboard, thường không nên là cảnh báo |

## Alertmanager làm gì

- **Group (gom nhóm):** 50 pod cùng lỗi thì gửi 1 tin, không phải 50.
- **Route (phân luồng):** `page` đi PagerDuty, `ticket` đi Slack của đúng đội.
- **Inhibit (ức chế):** cả cluster sập thì không cần thêm 200 cảnh báo của từng service.
- **Silence (tắt tạm):** khi bảo trì có kế hoạch. Agent chỉ soạn lệnh silence; người trực tự chạy.

## Đo độ "ồn"

Mỗi cảnh báo được xếp một loại:

| Loại | Dấu hiệu | Cách xử lý |
|------|----------|-----------|
| Có ích | Kêu và có người phải xử lý thật | Giữ, cập nhật runbook |
| Ồn | Kêu rồi tự hết, không ai làm gì | Tăng thời gian chờ `for`, đổi ngưỡng, hoặc chuyển sang cảnh báo burn rate |
| Trùng | Kêu cùng lúc với cảnh báo khác vì cùng nguyên nhân | Ức chế hoặc xóa |
| Sai mức | Gọi dậy cho việc có thể để sáng mai | Hạ xuống `ticket` |
| Chết | 90 ngày không kêu và không thể kêu | Viết test chứng minh nó kêu được, hoặc xóa |

Mục tiêu tham khảo cho một ca trực khỏe mạnh: trung bình không quá khoảng hai lần bị gọi mỗi ca 12 giờ,
và phần lớn lần gọi là có ích. Workflow [alert-tuning](../workflows/alert-tuning.md) làm việc này định kỳ.

## On-call

- **Luân phiên:** đủ người để mỗi người không trực quá dày; có người trực chính và người dự phòng.
- **Bàn giao ca:** ghi lại sự cố đang mở, silence đang bật (và khi nào hết), thay đổi rủi ro sắp tới.
- **Xem lại hằng tuần:** mọi lần bị gọi đều được xem; cảnh báo ồn đưa vào alert-tuning.

## Postmortem

Sau sự cố lớn, đội viết **postmortem không đổ lỗi** (blameless): tìm điều kiện của hệ thống và
quy trình đã cho phép lỗi xảy ra, thay vì tìm "ai làm sai". Kết quả là các việc cần làm cụ thể,
có người chịu trách nhiệm và hạn. Xem workflow [postmortem](../workflows/postmortem.md) và
[Xử lý sự cố](incident-response.md).

## Agent và skill liên quan

- Agent: `sre-engineer`, `incident-commander`.
- Skill: `alertmanager-alerting`, `runbooks-oncall-postmortem`, `slo-engineering`.
