# SecOps và phân loại cảnh báo

## Phòng ngừa và phát hiện

| | Trước khi thay đổi (phòng ngừa) | Khi hệ thống đang chạy (phát hiện và phản ứng) |
|--|--------------------------------|-----------------------------------------------|
| Câu hỏi | "Cấu hình này có an toàn không?" | "Có ai đang tấn công không?" |
| Agent | `cloud-security-engineer` | `secops-engineer` |

Không phòng ngừa nào hoàn hảo, nên luôn cần lớp phát hiện.

## Nguồn cảnh báo trên AWS

| Dịch vụ | Phát hiện gì |
|---------|--------------|
| GuardDuty | Hành vi đáng ngờ: credential dùng từ nơi lạ, gọi tới địa chỉ đào coin, dò quét |
| Security Hub | Gom phát hiện từ nhiều nguồn, so với chuẩn CIS |
| Inspector | Lỗ hổng phần mềm trong EC2, image ECR, Lambda |
| IAM Access Analyzer | Tài nguyên được chia sẻ ra ngoài account |
| CloudTrail | Nhật ký mọi lệnh gọi API: nguồn chính để điều tra |

## Phân loại (triage)

Mỗi cảnh báo được xếp vào một trong bốn loại:

| Loại | Nghĩa | Ví dụ |
|------|-------|-------|
| True positive | Tấn công thật | Access key bị dùng từ IP lạ để tạo user mới |
| Benign true positive | Đúng là có hành vi đó, nhưng là hành vi hợp lệ | Đợt pentest đã lên lịch |
| False positive | Báo nhầm | Quy tắc quá nhạy |
| Undetermined | Chưa đủ thông tin | Trên prod thì coi như thật cho tới khi chứng minh được |

Các bước: hiểu cảnh báo → có phải việc được dự kiến không → phạm vi (cùng user / IP / key
còn làm gì khác) → ảnh hưởng (dữ liệu nào, quyền nào, có tạo cửa hậu không) → kết luận.

## Cô lập (containment) nhưng giữ bằng chứng

Phản xạ sai thường gặp là **xóa ngay** máy hay key bị xâm nhập. Làm vậy là mất bằng chứng.
Đúng hơn là:

1. Lưu bằng chứng trước: snapshot ổ đĩa, xuất log, lưu phiên bản IAM policy.
2. Cô lập: gắn security group cách ly, **vô hiệu hóa** (không xóa) access key, gắn policy từ chối mọi thứ, thu hồi phiên đăng nhập.
3. Điều tra, rồi mới quyết định xóa hay dựng lại.

Nghi lộ credential: đề xuất đầu tiên luôn là vô hiệu hóa key đó.

## Ưu tiên lỗ hổng

Điểm CVSS cao chưa chắc là việc gấp nhất. Cần xét thêm: lỗ hổng đó **đang bị khai thác ngoài
thực tế** chưa (danh sách CISA KEV), và máy có **lộ ra Internet** không.

| Ưu tiên | Điều kiện |
|---------|-----------|
| P1 | Đang bị khai thác và lộ ra Internet |
| P2 | Nghiêm trọng và lộ ra ngoài, hoặc đã có mã khai thác công khai |
| P3 | Nghiêm trọng nhưng chỉ nội bộ |
| P4 | Còn lại, vá theo lịch thường |

## Agent áp dụng thế nào

`secops-engineer` chỉ đọc. Nó phân loại, dựng dòng thời gian tấn công, liệt kê dấu hiệu
(IP, key ID, principal), và soạn lệnh cô lập để bạn chạy. Sự cố đã xác nhận được chuyển cho
`incident-commander` điều phối.
