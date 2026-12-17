# FinOps

## FinOps là gì

FinOps là cách làm cho **chi phí cloud trở thành một thông số kỹ thuật**, được nhìn thấy và
cân nhắc như độ trễ hay độ tin cậy. Trên cloud, bất kỳ kỹ sư nào cũng có thể tạo ra hóa đơn
lớn chỉ bằng một dòng code, nên chi phí phải được thấy **trước** khi apply, không phải cuối
tháng.

Ba giai đoạn thường được nhắc tới: **Inform** (thấy được tiền đi đâu), **Optimize** (giảm
lãng phí), **Operate** (biến thành thói quen liên tục).

## Thấy được: tag phân bổ chi phí

Không có tag thì không biết tiền của ai. Mọi tài nguyên cần tag như `Environment`, `Owner`,
`CostCenter`, và phải bật chúng làm **cost allocation tag** trong AWS Billing.

## Những chỗ lãng phí hay gặp

| Chỗ | Vì sao |
|-----|--------|
| NAT Gateway | Tính tiền theo giờ và theo GB dữ liệu đi qua; dễ lớn khi traffic tới S3 / ECR không dùng VPC endpoint |
| Ổ EBS không gắn vào máy nào | Vẫn tính tiền dù không dùng |
| Snapshot cũ | Tích lũy dần theo thời gian |
| Elastic IP không dùng | Có phí |
| Load balancer không có traffic | Tính tiền theo giờ |
| Máy quá lớn so với tải | CPU dùng 5% nhưng trả tiền cho 100% |
| Truyền dữ liệu giữa AZ / region | Thường bị bỏ quên khi thiết kế |

## Rightsizing

Chọn lại kích thước máy cho vừa tải thật. Nhìn ít nhất **14 ngày** dữ liệu, dùng **p95 hoặc
đỉnh**, không dùng trung bình (trung bình che mất giờ cao điểm). AWS Compute Optimizer gợi
ý sẵn.

## Cam kết sử dụng: Savings Plans và Reserved Instances

Cam kết dùng một mức nhất định trong 1 hoặc 3 năm để được giảm giá đáng kể. Chỉ nên cam kết
cho **phần nền ổn định** (đã quan sát ít nhất 30 ngày), vì cam kết dư thì vẫn phải trả. Với
tải chịu được gián đoạn (batch, CI), **Spot** rẻ hơn nhiều.

## Ước tính chi phí trước khi apply

Công cụ như **Infracost** đọc plan Terraform và tính chi phí thay đổi theo tháng. Mỗi con số
cần ghi rõ giả định: region, 730 giờ / tháng, mức sử dụng, đơn vị tiền tệ.

## Agent áp dụng thế nào

`finops-analyst` chỉ đọc. Ở chế độ trước apply, nó tính `cost_delta` từ plan; vượt ngưỡng
ngân sách thì `change-gatekeeper` yêu cầu bạn duyệt. Ở chế độ kiểm toán, nó giải thích
những khoản tăng lớn nhất và xếp hạng các cách tiết kiệm theo số tiền, rủi ro và công sức.
Nó không tự tắt, xóa hay mua gì.
