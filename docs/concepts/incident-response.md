# Xử lý sự cố

## Nguyên tắc số một: khôi phục trước, tìm nguyên nhân sau

Khi người dùng đang bị ảnh hưởng, việc đầu tiên là làm cho dịch vụ chạy lại (giảm thiểu),
kể cả khi chưa hiểu hết vì sao hỏng. Tìm nguyên nhân gốc là việc của sau đó.

Câu hỏi hiệu quả nhất lúc đầu: **"Vừa có gì thay đổi?"** Phần lớn sự cố đến ngay sau một
lần deploy, đổi cấu hình hay đổi hạ tầng.

## Mức độ nghiêm trọng

| Mức | Nghĩa |
|-----|-------|
| SEV1 | Prod sập, mất dữ liệu, hoặc lộ lọt bảo mật ảnh hưởng nhiều người |
| SEV2 | Tính năng chính bị suy giảm, SLO đang bị đốt nhanh |
| SEV3 | Suy giảm nhỏ, có cách vòng |
| SEV4 | Chưa ảnh hưởng người dùng |

## Vai trò chỉ huy sự cố (Incident Commander)

Người chỉ huy **không tự tay sửa**. Họ điều phối: ai làm gì, quyết định giảm thiểu, giữ
dòng thời gian, cập nhật trạng thái cho mọi người. Khi mọi người cùng lao vào sửa mà không
ai điều phối, sự cố thường kéo dài hơn.

## Biện pháp giảm thiểu thường gặp

| Biện pháp | Đảo ngược được? |
|-----------|-----------------|
| Rollback lần deploy gần nhất | Có |
| Tắt feature flag | Có |
| Tăng số instance / pod | Có |
| Chuyển traffic sang region hoặc AZ khác | Thường có |
| Khôi phục database từ backup | Thường **không** (mất dữ liệu ghi sau thời điểm backup) |

Ưu tiên biện pháp đảo ngược được.

## Giữ bằng chứng

Đừng xóa pod, instance hay log lỗi trước khi đã lưu lại thông tin cần thiết. Thiếu bằng
chứng thì không tìm được nguyên nhân gốc, và sự cố sẽ lặp lại.

## Postmortem không đổ lỗi (blameless)

Sau sự cố, viết postmortem: chuyện gì xảy ra, ảnh hưởng bao nhiêu, dòng thời gian, nguyên
nhân gốc, yếu tố góp phần, việc cần làm tiếp. **Không đổ lỗi cho cá nhân**: nếu một người có
thể gây ra sự cố bằng một lệnh, lỗi nằm ở hệ thống cho phép điều đó. Mục tiêu là sửa hệ thống.

## Agent áp dụng thế nào

- `incident-commander` chỉ đọc. Nó xếp mức độ, dựng dòng thời gian, tìm thay đổi gần nhất (deploy, Argo CD, Terraform, CloudTrail), đề xuất 1 đến 3 biện pháp kèm rủi ro, và bạn là người chạy lệnh.
- Dấu hiệu bảo mật (hoạt động IAM lạ, đào coin, dữ liệu bị kéo ra ngoài) được chuyển ngay cho `secops-engineer` và coi là SEV1 cho tới khi loại trừ.
- Sau sự cố, `sre-engineer` nhận các việc cần làm tiếp (cảnh báo, SLO, runbook còn thiếu).
