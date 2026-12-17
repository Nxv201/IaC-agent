# Mức quyền L0 đến L4

## Vì sao cần chia mức

Một agent có thể sai, giống như một kỹ sư mới. Sai trong một file code thì sửa được trong
vài phút. Sai trên hạ tầng thật (xóa nhầm database, mở cổng ra Internet) có thể không
khôi phục được. Vì vậy mỗi agent chỉ được làm đến một mức nhất định, và các mức cao hơn
cần con người.

Đây là áp dụng của nguyên tắc **quyền tối thiểu** (least privilege): chỉ cấp đúng quyền cần
cho công việc, không hơn.

## Năm mức

| Mức | Tên | Được làm | Ví dụ | Ai mở khóa |
|-----|-----|----------|-------|-----------|
| L0 | Đọc | Xem cấu hình, log, metric, hóa đơn | `aws ec2 describe-instances`, `kubectl get pods` | Mặc định |
| L1 | Đề xuất | Sửa code trong repo, chạy plan / dry-run | `terraform plan`, `kubectl diff` | Mặc định |
| L2 | Áp dụng non-prod | Apply lên dev / staging từ plan đã review | `terraform apply plan.tfplan` trên dev | change-gatekeeper |
| L3 | Áp dụng prod | Apply lên prod, thao tác khi có sự cố theo runbook | apply prod, rollback | gatekeeper + người duyệt |
| L4 | Phá hủy | Xóa tài nguyên, dữ liệu, state; đổi IAM quản trị | `terraform destroy`, `kubectl delete` | Chỉ con người |

## Chế độ hiện tại: tối đa L1

Hiện tại mọi agent dừng ở L1. Agent viết code, chạy plan, rồi soạn lệnh apply trong
`commands_for_human` để bạn tự chạy. L2 đến L4 vẫn được mô tả trong thiết kế để sau này có
thể mở dần khi đã tin tưởng.

## Ba lớp bảo vệ

1. **Lời dặn trong prompt:** mỗi agent có quy tắc "chỉ plan". Có ích nhưng không đủ, vì
   mô hình có thể hiểu sai.
2. **Danh sách chặn lệnh của Claude Code** (`templates/settings.json`): chặn các lệnh như
   `terraform apply`, `kubectl delete` ngay cả khi agent cố chạy. Danh sách này không bao
   phủ hết mọi lệnh AWS CLI.
3. **Credential chỉ đọc:** đây là lớp mạnh nhất. Nếu role AWS chỉ có quyền đọc thì dù agent
   chạy lệnh gì, AWS cũng từ chối mọi thay đổi.

Hãy luôn có cả ba lớp. Lớp 3 là quan trọng nhất.

## Nhận diện môi trường

Agent không tin vào lời "đây là dev" một mình. Nó kiểm tra thêm account ID, tên workspace,
kube context, tag. Nếu các dấu hiệu mâu thuẫn, agent coi đó là **prod** và hỏi lại. Lý do:
coi nhầm prod là dev thì nguy hiểm, còn coi nhầm dev là prod chỉ khiến chậm hơn một chút.
