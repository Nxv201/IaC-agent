# Workflow rà soát bảo mật (security-review)

Dùng định kỳ (ví dụ hằng quý) hoặc trước một đợt audit. Nền tảng lý thuyết:
[Bảo mật cloud cơ bản](../concepts/cloud-security-basics.md),
[SecOps](../concepts/secops-triage.md), [Policy as code](../concepts/policy-as-code.md).

```text
1 Phạm vi → 2 Ba nhánh song song: cấu hình, mối đe dọa đang có, lỗ hổng
→ 3 Đối chiếu chuẩn → 4 Tổng hợp → 5 Chuyển tiếp
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Chọn account, region, cluster và bộ tham chiếu (CIS, Well-Architected) | platform-lead | Biết mình đo theo thước nào |
| 2a | Cấu hình: danh tính, mạng, dữ liệu, ghi log, Kubernetes | cloud-security-engineer | Phần lớn sự cố bảo mật cloud đến từ cấu hình sai |
| 2b | Cảnh báo GuardDuty / Security Hub còn mở, chỗ chưa có phát hiện | secops-engineer | Có thể đã có vấn đề đang diễn ra mà chưa ai xử lý |
| 2c | Lỗ hổng phần mềm (Inspector), tuổi AMI, mức vá | secops-engineer, cloud-ops-engineer | Lỗ hổng được ưu tiên theo việc có bị khai thác thật và có lộ ra Internet không |
| 3 | Đối chiếu với bộ tham chiếu, đạt / không đạt theo từng account | cloud-governance-engineer | Biến danh sách lỗi thành bức tranh tuân thủ |
| 4 | Bảng tổng hợp theo mức độ; lỗi critical báo ngay, không đợi cuối | cloud-security-engineer | Lỗi nghiêm trọng không nên chờ báo cáo |
| 5 | Sửa cấu hình → infra-change; vá → cloud-ops; thiếu phát hiện → secops; lặp lại → policy; bị tấn công → incident-response | platform-lead | Mỗi phát hiện có người chịu trách nhiệm rõ ràng |

## Ví dụ

```text
Chạy workflow security-review. Môi trường: prod. Tham chiếu: CIS AWS Foundations.
```

Điều bạn nhận được: bảng phát hiện, ví dụ "critical: security group của bastion mở cổng 22
cho 0.0.0.0/0, đề xuất bỏ bastion và dùng Session Manager"; "high: hai access key của user
CI không dùng trong 120 ngày"; mỗi dòng có cách sửa và agent sở hữu.
