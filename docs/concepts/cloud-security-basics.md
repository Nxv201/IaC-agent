# Bảo mật cloud cơ bản

## Mô hình trách nhiệm chung

AWS bảo vệ **hạ tầng của cloud** (trung tâm dữ liệu, phần cứng, mạng lõi). Bạn bảo vệ
**những gì bạn đặt trong cloud**: ai có quyền gì, cái gì mở ra Internet, dữ liệu có được mã
hóa không. Phần lớn sự cố bảo mật trên cloud đến từ cấu hình sai ở phía bạn, không phải lỗi
của AWS.

## IAM và quyền tối thiểu

IAM quyết định **ai** (user, role, service) được **làm gì** (action) trên **cái gì**
(resource). Quyền tối thiểu nghĩa là cấp đúng những gì cần.

```jsonc
// Nguy hiểm: mọi quyền trên mọi thứ
{ "Effect": "Allow", "Action": "*", "Resource": "*" }

// Tốt: chỉ đọc một bucket cụ thể
{ "Effect": "Allow", "Action": ["s3:GetObject"], "Resource": "arn:aws:s3:::app-logs/*" }
```

Nguyên tắc thực tế:

- Dùng **role** với credential ngắn hạn (SSO, OIDC), tránh access key dài hạn.
- Không dùng tài khoản root cho việc hằng ngày.
- Bật IAM Access Analyzer để thấy tài nguyên nào chia sẻ ra ngoài.

## Mạng

- Database và dịch vụ nội bộ nằm ở **subnet private**, không có IP công khai.
- Security group chỉ mở đúng cổng, đúng nguồn. Mở `0.0.0.0/0` cho SSH (22), RDP (3389) hay cổng database là lỗi nghiêm trọng.
- Truy cập máy chủ qua AWS Systems Manager Session Manager thay vì mở SSH.

## Dữ liệu

- **Mã hóa khi lưu** (at rest): S3, EBS, RDS bật mã hóa KMS.
- **Mã hóa khi truyền** (in transit): bắt buộc TLS.
- S3 bật **Block Public Access** ở cấp account.

## Secret

Mật khẩu, token, key **không bao giờ** nằm trong code, file biến hay log. Lưu trong AWS
Secrets Manager hoặc SSM Parameter Store, ứng dụng đọc khi chạy. Trong Kubernetes dùng
External Secrets để kéo từ Secrets Manager.

## Ghi log

CloudTrail (ai gọi API gì), VPC Flow Logs (lưu lượng mạng), log truy cập S3 và ALB. Không có
log thì khi bị tấn công sẽ không biết chuyện gì đã xảy ra.

## Tham chiếu

- **CIS AWS Foundations Benchmark**: danh sách kiểm tra cấu hình bảo mật cơ bản.
- **AWS Well-Architected, trụ cột Security**.

Hiện chưa bắt buộc tuân thủ khung nào; agent dùng chúng làm tham chiếu khi đề xuất.

## Agent áp dụng thế nào

`cloud-security-engineer` review **trước khi** thay đổi được apply, xếp mức độ
critical / high / medium / low. Phát hiện **critical** sẽ chặn thay đổi. Phần phát hiện tấn
công khi hệ thống đang chạy là của `secops-engineer` (xem [SecOps](secops-triage.md)).
