# SLI, SLO và error budget

## Ba khái niệm

| Từ | Nghĩa | Ví dụ |
|----|-------|-------|
| **SLI** (chỉ số) | Thứ đo được, phản ánh trải nghiệm người dùng | Tỷ lệ request trả về không lỗi; tỷ lệ request nhanh hơn 300 ms |
| **SLO** (mục tiêu) | Mức SLI mà ta cam kết trong một khoảng thời gian | 99,9% request thành công trong 30 ngày |
| **Error budget** (ngân sách lỗi) | Phần được phép hỏng: 100% trừ SLO | 0,1% request được phép lỗi |

Điểm mấu chốt: **100% không phải là mục tiêu đúng**. Càng gần 100% càng đắt, và người dùng
không phân biệt được 99,99% với 100%. Error budget biến độ tin cậy thành một con số để cân
bằng với tốc độ ra tính năng.

## Error budget dùng để làm gì

```text
SLO 99,9% trong 30 ngày  ->  được phép hỏng khoảng 43 phút / 30 ngày
```

- Còn nhiều budget: cứ tự tin deploy, thử nghiệm.
- Gần hết budget: chậm lại, ưu tiên sửa độ ổn định.
- Hết budget: tạm dừng thay đổi rủi ro cho tới khi ổn định lại.

## Đo cái người dùng cảm nhận, không phải CPU

CPU 95% chưa chắc người dùng bị ảnh hưởng. Tỷ lệ lỗi 5% thì chắc chắn có. SLI nên đo ở chỗ
gần người dùng nhất có thể (load balancer, API gateway).

## Cảnh báo theo burn rate

**Burn rate** là tốc độ tiêu budget so với mức "vừa đủ hết đúng cuối kỳ". Burn rate 1 nghĩa
là hết budget đúng sau 30 ngày; burn rate 14,4 nghĩa là trong 1 giờ tiêu khoảng 2% budget
của cả tháng.

Thay vì báo động khi "tỷ lệ lỗi > 1%" (dễ báo nhầm vì một đợt lỗi ngắn), ta báo khi budget
bị đốt nhanh **trên cả cửa sổ ngắn và cửa sổ dài** (ví dụ 5 phút và 1 giờ). Cách này vừa
bắt sự cố lớn nhanh, vừa ít báo động giả.

| Mức | Điều kiện ví dụ | Hành động |
|-----|-----------------|-----------|
| Gọi người trực (page) | Burn rate ≥ 14,4 trên 1 giờ và 5 phút | Xử lý ngay |
| Tạo ticket | Burn rate ≥ 1 trên 3 ngày và 6 giờ | Xử lý trong giờ làm việc |

## Mỗi cảnh báo phải có runbook

Runbook là hướng dẫn từng bước khi cảnh báo kêu: kiểm tra gì, ở đâu, làm gì. Người trực
lúc 3 giờ sáng không nên phải nghĩ từ đầu.

## Agent áp dụng thế nào

`sre-engineer` đề xuất SLI và SLO, viết cảnh báo burn rate dạng code (CloudWatch alarm hoặc
PrometheusRule; Prometheus và Grafana là lựa chọn ưu tiên), viết runbook, và chấm điểm production readiness. Kết
quả SLO cũng được `cicd-engineer` dùng làm tiêu chí canary.

Đi sâu hơn: skill `slo-engineering` (bảng burn rate đầy đủ, chính sách error budget, sinh rule bằng Sloth/Pyrra) và workflow [slo-definition](../workflows/slo-definition.md).
