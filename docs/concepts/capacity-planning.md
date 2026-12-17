# Hoạch định năng lực (capacity planning) và load test

## Câu hỏi cần trả lời

"Nếu lượng truy cập tăng gấp 3 vào đợt khuyến mãi tháng sau, hệ thống có chịu nổi không,
và cái gì sẽ hết trước?"

## Ba khái niệm

| Khái niệm | Giải thích |
|-----------|-----------|
| **Saturation (độ bão hòa)** | Tài nguyên đã dùng gần hết: CPU, bộ nhớ, số kết nối database, số IP trong subnet, quota của AWS |
| **Headroom (khoảng dư)** | Phần còn trống ở lúc cao điểm. Thường nhắm dưới khoảng 70% của tài nguyên hết trước, và vẫn chịu được khi mất một AZ |
| **Forecast (dự báo)** | Dựa trên dữ liệu quá khứ để đoán ngày tài nguyên chạm ngưỡng. PromQL có `predict_linear` cho việc này |

## Cái gì hay hết trước

- Số pod tối đa của autoscaler (HPA `maxReplicas`) hoặc giới hạn node của Karpenter.
- Số IP còn trống trong subnet (trên EKS mỗi pod chiếm một IP).
- Kết nối tối đa của RDS, IOPS của ổ đĩa.
- **Quota của AWS**, ví dụ số vCPU được phép chạy cho một loại máy. Quota tăng cần xin trước, có khi mất vài ngày.

## Load test

Load test là bắn lượng truy cập giả vào hệ thống để xem nó chịu được bao nhiêu.

1. **Có mục tiêu rõ:** "p99 dưới 300 ms ở mức 2 lần cao điểm năm ngoái".
2. **Chạy ở staging hoặc môi trường riêng**, không chạy ở production trong chế độ hiện tại.
3. **Không gọi dịch vụ bên thứ ba thật** (cổng thanh toán, gửi email): dùng bản giả.
4. **Có điều kiện dừng:** lỗi vượt ngưỡng thì dừng ngay.
5. **Tìm "điểm gãy":** mức tải mà độ trễ tăng vọt hoặc lỗi bắt đầu xuất hiện. Năng lực thật là mức ngay trước điểm gãy, trừ đi headroom.

Agent viết kịch bản k6 và kiểm tra cú pháp; lệnh chạy load test thật được đưa vào
`commands_for_human` vì nó tạo tải thật lên hệ thống.

## Đừng quên chi phí

Mỗi đề xuất tăng năng lực đi kèm chi phí hằng tháng do `finops-analyst` ước tính, và các lựa
chọn rẻ hơn như máy Graviton, Spot cho service không giữ trạng thái, hoặc chỉ tăng tạm thời
trong đợt cao điểm.

## Agent, skill và workflow liên quan

- Agent: `sre-engineer`, `k8s-platform-engineer`, `finops-analyst`.
- Skill: `capacity-load-testing`.
- Workflow: [capacity-review](../workflows/capacity-review.md).
