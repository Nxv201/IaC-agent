# Policy as code

## Ý tưởng chính

Quy định của tổ chức ("mọi bucket phải mã hóa", "không ai được tạo tài nguyên ở region
ngoài Singapore", "mọi tài nguyên phải có tag Owner") được **viết thành code** và kiểm tra
tự động, thay vì nằm trong một file Word mà ít ai đọc.

## Ba điểm kiểm tra

| Khi nào | Công cụ ví dụ | Tác dụng |
|---------|--------------|----------|
| Trước khi merge (trên plan / code) | Checkov, OPA / Conftest, tflint | Bắt lỗi sớm nhất, rẻ nhất |
| Khi gọi API trên AWS | Service Control Policies (SCP) trong AWS Organizations | Chặn cứng, kể cả với người có quyền admin trong account |
| Sau khi tạo (liên tục) | AWS Config rules, Security Hub | Phát hiện tài nguyên sai chuẩn đang tồn tại |
| Trong Kubernetes | Kyverno, OPA Gatekeeper | Từ chối manifest sai chuẩn khi đưa vào cluster |

## Audit trước, deny sau

Một policy mới nên chạy ở chế độ **chỉ cảnh báo** (audit) trước để xem nó sẽ chặn những gì,
rồi mới chuyển sang **chặn** (deny). Một SCP viết sai có thể khóa toàn bộ tổ chức, kể cả
chính người quản trị.

## Landing zone

Landing zone là bộ khung account được dựng sẵn với các policy này: account riêng cho log,
cho bảo mật, cho từng môi trường; CloudTrail bật toàn tổ chức; SCP cấm các hành vi nguy
hiểm. AWS Control Tower là cách dựng landing zone có sẵn của AWS.

## Agent áp dụng thế nào

- `cloud-governance-engineer` (đợt 3) sẽ sở hữu nội dung policy và báo cáo tuân thủ.
- Hiện tại `iac-engineer` chạy checkov / tflint khi có, và `cloud-security-engineer` dùng CIS và Well-Architected làm tham chiếu.
- `change-gatekeeper` chỉ đọc kết quả kiểm tra policy như một điều kiện, không tự viết policy.
