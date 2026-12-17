# Infrastructure as Code (IaC)

## Ý tưởng chính

Thay vì bấm chuột trên AWS Console để tạo máy chủ, mạng, database, ta **mô tả hạ tầng
bằng file văn bản** rồi để công cụ tạo ra đúng như mô tả. File đó nằm trong Git như code
ứng dụng.

Lợi ích:

- **Lặp lại được:** dựng môi trường staging giống hệt prod bằng cùng một code.
- **Review được:** mọi thay đổi đi qua pull request, có người đọc trước khi áp dụng.
- **Có lịch sử:** `git log` cho biết ai đổi gì, khi nào, vì sao.
- **Khôi phục được:** mất môi trường thì dựng lại từ code.

## Khai báo (declarative) và mệnh lệnh (imperative)

| Kiểu | Bạn viết | Ví dụ |
|------|----------|-------|
| Khai báo | Trạng thái **mong muốn**: "cần 1 bucket tên X, có mã hóa" | Terraform, CloudFormation, manifest Kubernetes |
| Mệnh lệnh | **Các bước**: "tạo bucket, rồi bật mã hóa" | Script bash / Python gọi AWS CLI |

Với kiểu khai báo, công cụ tự so sánh trạng thái mong muốn với thực tế và tính ra cần làm
gì. Vì vậy chạy lại nhiều lần vẫn an toàn (tính **idempotent**). Script mệnh lệnh thì phải
tự lo việc này, nên agent yêu cầu mọi script phải có chế độ dry-run.

## Terraform và CloudFormation

| | Terraform | CloudFormation |
|--|-----------|----------------|
| Nhà phát triển | HashiCorp (bản mở: OpenTofu) | AWS |
| Phạm vi | Nhiều cloud và dịch vụ | Chỉ AWS |
| Lưu trạng thái | File **state** (nên để trên S3, có khóa) | AWS tự quản lý trong stack |
| Xem trước thay đổi | `terraform plan` | Change set |

## State là gì và vì sao quan trọng

Terraform ghi lại "tài nguyên nào trong code ứng với tài nguyên nào trên AWS" vào file
state. Nếu state hỏng hoặc hai người cùng sửa một lúc, Terraform có thể tạo trùng hoặc
xóa nhầm. Vì vậy:

- State để trên S3, có **khóa** (lock) để hai lần chạy không đè nhau.
- Mỗi môi trường và mỗi thành phần có state riêng, để lỗi ở một chỗ không lan ra chỗ khác.
- Không bao giờ sửa state bằng tay; `iac-engineer` bị cấm chạy `terraform state rm/mv`.

## Agent áp dụng thế nào

`iac-engineer` viết code, chạy `fmt`, `validate`, công cụ quét (tflint, checkov), rồi chạy
plan. Mọi tài nguyên phải có tag bắt buộc (`Environment`, `Owner`, `CostCenter`,
`ManagedBy`) để biết của ai và tính tiền cho ai. Tài nguyên giữ dữ liệu được bảo vệ khỏi bị
xóa (`prevent_destroy` hoặc `DeletionPolicy: Retain`).

Đọc tiếp: [Plan và apply](plan-vs-apply.md).
