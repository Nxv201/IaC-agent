# Drift (lệch cấu hình)

## Drift là gì

Drift là khi **hạ tầng thật khác với code**. Thường do ai đó sửa trực tiếp trên AWS Console
("chỉ mở tạm cổng này để debug"), một script chạy ngoài Terraform, hoặc AWS tự thay đổi
(ví dụ nâng phiên bản nhỏ của database).

Drift nguy hiểm vì:

- Lần apply tiếp theo có thể **xóa mất** thay đổi thủ công mà ai đó đang dựa vào.
- Code không còn mô tả đúng hệ thống, nên dựng lại môi trường từ code sẽ ra kết quả khác.
- Thay đổi thủ công thường bỏ qua review bảo mật.

## Phát hiện drift

| Công cụ | Lệnh |
|---------|------|
| Terraform | `terraform plan -refresh-only` (chỉ so sánh, không đề xuất sửa code) |
| CloudFormation | `aws cloudformation detect-stack-drift` rồi `describe-stack-resource-drifts` |
| Kubernetes + GitOps | Argo CD hiện trạng thái `OutOfSync` |

## Xử lý drift: ba lựa chọn

| Lựa chọn | Khi nào |
|----------|---------|
| **Đưa vào code** (import hoặc sửa code cho khớp) | Thay đổi thủ công là đúng và cần giữ |
| **Quay lại theo code** (apply lần sau sẽ ghi đè) | Thay đổi thủ công là sai hoặc tạm thời |
| **Hỏi người sở hữu** | Không rõ vì sao có thay đổi |

## Agent áp dụng thế nào

`iac-engineer` báo cáo từng tài nguyên bị lệch, khác ở đâu, và đề xuất một trong ba lựa
chọn trên. Agent **không bao giờ "sửa" drift bằng cách apply**; việc đó là của bạn sau khi
đã quyết định.

Cách phòng drift tốt nhất là chặn sửa tay trên prod: chỉ cho phép thay đổi qua pipeline,
và dùng [policy as code](policy-as-code.md) để phát hiện sớm.
