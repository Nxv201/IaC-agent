# Workflow rà soát năng lực (capacity-review)

Dùng mỗi quý, hoặc trước một đợt cao điểm đã biết (khuyến mãi, ra mắt sản phẩm).
Nền tảng lý thuyết: [Hoạch định năng lực và load test](../concepts/capacity-planning.md).

```text
1 Phạm vi → 2 Đo → 3 Giới hạn và quota → 4 Dự báo → 5 (Kế hoạch load test) → 6 Đề xuất → 7 Tính giá → 8 Duyệt → 9 Báo cáo
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Service nào, đợt cao điểm ngày nào, gấp mấy lần | platform-lead | |
| 2 | Đỉnh tải 30–90 ngày và tài nguyên nào bão hòa trước | sre-engineer | Biết "nút cổ chai" trước khi bàn chuyện tăng máy |
| 3 | HPA, giới hạn node, IP trong subnet, kết nối database, quota AWS (chỉ đọc) | k8s-platform-engineer, iac-engineer | Quota cần xin trước, có khi mất vài ngày |
| 4 | Ngày mỗi tài nguyên chạm ngưỡng, kể cả khi mất một AZ | sre-engineer | Dự báo bằng dữ liệu |
| 5 | Nếu khả năng tự co giãn chưa được kiểm chứng: kế hoạch load test k6 ở staging | sre-engineer | Bạn tự chạy lệnh load test |
| 6 | Đề xuất tăng giới hạn, đổi loại máy, thêm read replica, xin quota | sre-engineer, cloud-architect | Mỗi đề xuất sau đó đi qua workflow infra-change |
| 7 | Chi phí hằng tháng và lựa chọn rẻ hơn | finops-analyst | Năng lực luôn đi kèm tiền |
| 8 | Duyệt các thay đổi đi kèm | change-gatekeeper | |
| 9 | Bảng: tài nguyên, đỉnh hiện tại, giới hạn, dự báo, hành động, chi phí, hạn | platform-lead | |

## Ví dụ

```text
Chạy workflow capacity-review cho checkout và orders. Đợt sale ngày 15/1, dự kiến gấp 3 lần cao điểm thường.
```
