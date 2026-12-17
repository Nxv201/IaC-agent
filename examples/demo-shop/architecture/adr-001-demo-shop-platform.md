# ADR-001: Nền tảng chạy demo-shop trên AWS

- Trạng thái: Đã chấp nhận (cho môi trường dev)
- Người đề xuất: agent cloud-architect (workflow infra-change, bước 2)
- Người duyệt: owner team-shop

## Bối cảnh

demo-shop là API HTTP nhỏ dùng PostgreSQL. Lưu lượng dự kiến thấp (dưới 50 request/giây), dữ liệu đơn hàng
cần giữ, nhóm muốn dùng Kubernetes và GitOps để sau này thêm service khác dùng chung nền tảng.

## Quyết định

| Hạng mục | Chọn | Phương án không chọn và lý do |
|----------|------|-------------------------------|
| Runtime | EKS, 1 managed node group | ECS Fargate: đơn giản và rẻ hơn cho 1 service, nhưng nhóm đã chọn Kubernetes + GitOps cho nhiều service sau này |
| Mạng | VPC 3 AZ, 3 tầng subnet: public, app, db | 2 tầng (public/private): DB nằm chung tầng với app, khó giới hạn đường ra Internet của DB |
| NAT | 1 NAT ở dev, 1 NAT mỗi AZ ở prod (`single_nat_gateway`) | 3 NAT ở dev: thêm khoảng 86 USD/tháng cho môi trường không cần HA |
| Database | RDS PostgreSQL 17, single-AZ ở dev, Multi-AZ ở prod | Aurora Serverless v2: co giãn tốt nhưng giá tối thiểu cao hơn db.t4g.micro nhiều lần với tải nhỏ |
| Mật khẩu DB | `manage_master_user_password` (RDS giữ trong Secrets Manager, tự xoay vòng) | Mật khẩu trong tfvars / biến: rò vào state và lịch sử Git |
| Ứng dụng đọc secret | External Secrets Operator + EKS Pod Identity | IRSA: vẫn tốt, nhưng Pod Identity không cần OIDC provider và trust policy theo từng cluster |
| Truy cập API server | Private, mở public cho danh sách CIDR khi cần | Public cho 0.0.0.0/0: bề mặt tấn công lớn, bị validation chặn |
| Mã hóa | KMS cho Kubernetes Secret, RDS storage, ECR | Không mã hóa etcd envelope: không đạt CIS EKS |
| State Terraform | Một gốc `live/dev` cho demo; dự án thật tách network / eks / data | Tách ngay: đúng chuẩn skill `terraform-aws` nhưng plan offline cần `terraform_remote_state`, phải có backend thật |

## Hệ quả

- Dev có một điểm lỗi đơn ở NAT và RDS. Chấp nhận được cho dev, **không** chấp nhận cho prod.
- Tổng kết nối DB = số pod x `DB_POOL_MAX` phải nhỏ hơn `max_connections` của RDS (db.t4g.micro khoảng 80). Ghi vào HPA và runbook.
- Plan offline không phát hiện được lỗi quota hay version không hỗ trợ; trước khi apply thật phải plan lại với credential chỉ đọc.

## Tiêu chí nghiệm thu

1. `terraform plan` không có `replace` hay `delete`; RDS có `deletion_protection` và `prevent_destroy`.
2. RDS không public, chỉ nhận 5432 từ security group của EKS.
3. Subnet db không có route `0.0.0.0/0`.
4. Không có mật khẩu hay access key trong code, tfvars hay state.
5. Mọi tài nguyên có tag `Project`, `Environment`, `Owner`, `CostCenter`, `ManagedBy`.
