# Plan và apply

## Hai bước tách biệt

| Bước | Làm gì | Có thay đổi hạ tầng không |
|------|--------|---------------------------|
| **Plan** (xem trước) | So sánh code với thực tế, liệt kê sẽ tạo / sửa / xóa gì | Không |
| **Apply** (áp dụng) | Thực hiện đúng những gì plan đã liệt kê | Có |

Giống như xem bản xem trước trước khi in: plan cho bạn thấy chính xác điều gì sắp xảy ra,
để bắt lỗi trước khi nó thành sự cố.

Các công cụ tương đương:

| Công cụ | Xem trước | Áp dụng |
|---------|-----------|---------|
| Terraform | `terraform plan -out=plan.tfplan` | `terraform apply plan.tfplan` |
| CloudFormation | `create-change-set` + `describe-change-set` | `execute-change-set` |
| Kubernetes | `kubectl diff`, `kubectl apply --dry-run=server` | `kubectl apply` (hoặc GitOps sync) |
| Helm | `helm diff upgrade` | `helm upgrade` |
| Ansible | `ansible-playbook --check --diff` | `ansible-playbook` |

## Đọc plan Terraform

```text
  + create     tạo mới
  ~ update     sửa tại chỗ, tài nguyên vẫn giữ nguyên
  - destroy    xóa
-/+ replace    xóa rồi tạo lại  <- nguy hiểm nhất
```

**Replace** là chỗ người mới hay bỏ sót. Một số thuộc tính không đổi tại chỗ được (ví dụ
đổi tên một database, đổi AZ của một ổ EBS). Khi đó Terraform **xóa tài nguyên cũ và tạo
cái mới**. Với database hay ổ đĩa, điều đó có nghĩa là **mất dữ liệu**. Dòng cần tìm:

```text
# aws_db_instance.main must be replaced
-/+ resource "aws_db_instance" "main" {
      ~ identifier = "orders" -> "orders-v2" # forces replacement
```

Với CloudFormation, tìm `Replacement: True` trong change set.

## Vì sao "apply đúng file plan đã review"

Nếu bạn review plan lúc 9 giờ, rồi 11 giờ mới chạy `terraform apply` (không kèm file plan),
Terraform sẽ **plan lại**. Trong 2 tiếng đó, code hoặc hạ tầng có thể đã đổi, và cái được
áp dụng không còn là cái bạn đã đọc. Vì vậy Iron Law số 1 là: apply đúng file plan
(`plan.tfplan`) hoặc đúng change set đã được duyệt.

## Agent áp dụng thế nào

- `iac-engineer` chỉ được plan. Kết quả luôn có bảng đếm create / update / replace / delete.
- `change-gatekeeper` đọc chính plan (dạng JSON từ `terraform show -json`), không đọc bản tóm tắt. Mọi `replace` hoặc `delete` trên tài nguyên có dữ liệu sẽ cần bạn duyệt.
- Lệnh apply được đưa vào `commands_for_human`; bạn là người chạy.
