# Bước 2: Hạ tầng AWS bằng Terraform (workflow infra-change)

Mục tiêu: có VPC, EKS, RDS, ECR dưới dạng code Terraform, chạy `plan` được, đã qua review bảo mật,
chi phí và cổng kiểm tra. **Không apply.**

```text
1 Phạm vi → 2 Thiết kế (ADR) → 3 Code + plan → 4 Review: bảo mật ∥ chi phí → 5 Cổng kiểm tra → 6 Bạn apply → 7 Xác minh
```

Giải thích chi tiết workflow: [docs/workflows/infra-change.md](../../../docs/workflows/infra-change.md).

## Gõ gì

```text
/iac-infra-change Môi trường: dev. Region: ap-southeast-1.
Tạo hạ tầng cho demo-shop:
- VPC 10.20.0.0/16 trên 3 AZ, tách subnet public / app / db, DB không ra Internet.
- EKS 1.34, 1 node group 2-4 node t3.medium trong subnet app, API server không public.
- RDS PostgreSQL 17 db.t4g.micro, mã hóa, backup 7 ngày, chỉ nhận kết nối từ EKS. Không để mật khẩu trong code.
- ECR cho image demo-shop/api.
Code đặt ở infra/terraform (modules/ và live/dev/). Owner: team-shop, CostCenter: demo.
Chưa có tài khoản AWS: hãy làm sao để plan chạy được ở chế độ offline và ghi rõ giới hạn.
```

Bạn chỉ gõ **một lần**. Phiên chính của Claude Code đọc skill `iac-infra-change`, rồi tự gọi lần lượt
platform-lead, cloud-architect, iac-engineer, sau đó cloud-security-engineer và finops-analyst **song song**,
cuối cùng change-gatekeeper. Nó chỉ dừng hỏi bạn khi thiếu thông tin hoặc ở cổng cần người duyệt.
Không nhớ lệnh thì gõ bằng lời ("Tạo hạ tầng cho demo-shop ở dev: VPC…"), Claude tự chọn workflow.

## Agent trả về từng giai đoạn (mẫu, rút gọn)

### Giai đoạn 1: platform-lead xác định phạm vi

```text
Thay đổi: tài nguyên AWS (IaC). Môi trường: dev.
Bằng chứng môi trường: tfvars environment=dev; không có credential nên không đọc được account ID
→ chỉ 1 tín hiệu. Vì là môi trường dev, chế độ offline và không ai apply, cho phép tiếp tục và ghi chú lại.
Topology thay đổi (VPC, cluster, database mới) → cần giai đoạn 2.
```

### Giai đoạn 2: cloud-architect viết ADR

Kết quả: [architecture/adr-001-demo-shop-platform.md](../architecture/adr-001-demo-shop-platform.md).
Hãy đọc bảng "Phương án không chọn": đó là luật ABC (Always Be Coaching) của bộ agent, mọi quyết định
phải nêu trade-off và một phương án đã loại.

### Giai đoạn 3: iac-engineer viết code và chạy plan

Code: [`infra/terraform/`](../infra/terraform/). Agent tự chạy (mức L1):

```bash
cd infra/terraform/live/dev
terraform fmt -check -recursive ../..
terraform init
terraform validate
terraform plan -out=dev.tfplan
terraform show -json dev.tfplan | jq -r '.resource_changes[] | select(.change.actions != ["no-op"]) | "\(.change.actions | join(",")) \(.address)"'
```

Tóm tắt plan agent trả về:

```text
status: DONE_WITH_CONCERNS
Plan: 63 to add, 0 to change, 0 to destroy.

| Nhóm     | Tài nguyên chính                                                              | Số |
| network  | VPC, 9 subnet, IGW, 1 NAT + EIP, 5 route table, flow logs (REJECT) + IAM role | 35 |
| eks      | cluster 1.34, node group, 4 add-on, KMS key + alias, 2 IAM role, log group    | 16 |
| rds      | db instance, parameter group (force_ssl), subnet group, SG + 1 ingress rule   |  5 |
| khác     | ECR + lifecycle, 2 secret (vỏ), IAM role + pod identity cho External Secrets  |  7 |

replace / delete: không có.
Bảo vệ dữ liệu: RDS deletion_protection=true, prevent_destroy, final snapshot.

Concerns:
- Plan chạy offline (offline_plan=true, credential giả): chưa kiểm tra quota, version EKS/Postgres ở region,
  tên trùng. Phải plan lại với credential chỉ đọc trước khi apply.
- State cục bộ (backend.tf): đổi sang S3 + use_lockfile trước khi dùng chung.

blast_radius: tạo mới hoàn toàn, không đụng tài nguyên có sẵn. Nếu hỏng giữa chừng: chỉ dev của demo-shop.
rollback_plan: chưa có người dùng → terraform destroy (L4, con người chạy) sau khi tắt deletion_protection của RDS.
```

Kết quả plan đầy đủ (chạy thật, offline): [sample-output/terraform-plan-dev.txt](../sample-output/terraform-plan-dev.txt),
danh sách gọn: [sample-output/terraform-plan-dev-summary.txt](../sample-output/terraform-plan-dev-summary.txt).

### Giai đoạn 4a: cloud-security-engineer

```text
verdict: PASS_WITH_FINDINGS
- [PASS] RDS publicly_accessible=false, chỉ nhận 5432 từ cluster security group.
- [PASS] Mật khẩu RDS do RDS quản lý trong Secrets Manager; không có secret trong tfvars/state.
- [PASS] EKS: envelope encryption bằng KMS (xoay vòng khóa), audit log bật, access entry (API) thay aws-auth.
- [PASS] API server: public_access_cidrs có validation chặn 0.0.0.0/0; mặc định private.
- [LOW]  Flow logs chỉ ghi REJECT. Đủ cho dev; prod nên ghi ALL vào S3 để điều tra.
- [LOW]  Node có AmazonSSMManagedInstanceCore: tiện vá lỗi/Session Manager, nhưng mở thêm đường vào node.
         Giữ ở dev, xem lại ở prod.
- [INFO] ECR dùng khóa KMS do AWS quản lý; khóa riêng chỉ cần khi phải kiểm soát key policy.
```

### Giai đoạn 4b: finops-analyst

```text
verdict: WITHIN_BUDGET (ngưỡng dev: 300 USD/tháng)
cost_delta: +~230 USD/tháng (ap-southeast-1, giá on-demand, ước tính)
| Hạng mục                    | USD/tháng |
| EKS control plane           | ~73       |
| 2 x t3.medium + EBS 30 GB   | ~82       |
| NAT Gateway (chưa tính data)| ~43       |
| RDS db.t4g.micro + 20 GB gp3| ~22       |
| KMS, Secrets Manager, EIP, log | ~10    |
Gợi ý: tắt node group ngoài giờ (min 0) hoặc dùng SPOT cho dev → giảm ~50 USD.
Phương án không chọn: VPC endpoint cho ECR/S3 thay NAT, chỉ có lời khi lưu lượng kéo image lớn.
```

### Giai đoạn 5: change-gatekeeper

```text
verdict: PASS (non-prod)
Đã đọc: plan (63 create, 0 replace/delete), security PASS_WITH_FINDINGS (không có high), cost WITHIN_BUDGET.
Điều kiện trước khi apply:
  1. Đổi backend sang S3 có khóa.
  2. Plan lại với credential chỉ đọc (offline_plan=false) và review lại diff.

commands_for_human:
# dev, account demo-shop-dev. Chỉ chạy sau khi hoàn thành 2 điều kiện trên.
cd infra/terraform/live/dev
terraform plan -var offline_plan=false -out=dev.tfplan   # với AWS_PROFILE chỉ đọc
terraform apply dev.tfplan                               # với AWS_PROFILE có quyền ghi, đúng plan file vừa review
```

## Vì sao như vậy

- **Agent dừng ở plan.** `terraform apply` bị chặn trong `.claude/settings.json` và bị cấm bởi Iron Law 1. Lệnh apply chỉ xuất hiện trong `commands_for_human`, kèm điều kiện.
- **Apply đúng plan file đã review** (`terraform apply dev.tfplan`), không plan lại rồi apply: thứ bạn duyệt chính là thứ được thực hiện.
- **Không có data source gọi API** (ví dụ `aws_availability_zones`, `aws_caller_identity`): AZ được ghi cứng trong tfvars. Đó là thứ giúp plan chạy offline; `aws_iam_policy_document` thì được vì nó tính cục bộ.
- **Map key cố định cho security group** (`{ eks = ... }`) thay vì `toset([...])`: ID security group chỉ biết sau apply, `for_each` trên set giá trị chưa biết sẽ làm plan lỗi. Đây là lỗi thật mà agent gặp và sửa khi viết demo này.

## Tự thử

Trong Claude Code, thử các yêu cầu sau và so sánh plan:

```text
Dùng agent iac-engineer ở chế độ review. Môi trường: dev.
Nếu tôi đổi identifier của RDS từ demo-shop-dev thành shop-dev thì plan sẽ ra sao?
```

Bạn sẽ thấy agent cảnh báo `replace` trên RDS (xóa và tạo lại database) và gatekeeper trả `NEEDS_APPROVAL`.

Tiếp theo: [Bước 3: Đưa service lên Kubernetes](03-new-service-onboarding.md).
