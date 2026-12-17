# Workflow phát hiện drift (drift-detection)

Dùng định kỳ (ví dụ hằng tuần) hoặc khi nghi có người sửa tay. Nền tảng lý thuyết: [Drift](../concepts/drift.md).

```text
1 Phạm vi → 2 Phát hiện (IaC song song GitOps) → 3 Phân loại → 4 Xét bảo mật → 5 Chuyển tiếp → 6 Báo cáo
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Liệt kê state, stack, cluster, ứng dụng Argo CD cần kiểm tra | platform-lead | Biết rõ đã kiểm tra gì và chưa kiểm tra gì |
| 2 | `terraform plan -refresh-only`, `detect-stack-drift`, trạng thái sync của Argo CD | iac-engineer, k8s-platform-engineer | Hai thế giới (AWS và cluster) có công cụ phát hiện khác nhau |
| 3 | Với mỗi chỗ lệch: giá trị trong code, giá trị thật, ai đổi (từ CloudTrail), đề xuất | iac-engineer, k8s-platform-engineer | Không phải drift nào cũng sai; có khi thay đổi tay là đúng và cần đưa vào code |
| 4 | Đánh dấu drift làm rộng quyền hoặc mở ra ngoài | cloud-security-engineer | Một security group bị mở tay là ưu tiên cao nhất, bất kể đề xuất ở bước 3 |
| 5 | Sửa qua workflow infra-change; drift lặp lại thì xin policy phòng ngừa | platform-lead | Không bao giờ "sửa" drift bằng cách apply vội |
| 6 | Báo cáo dạng bảng | platform-lead | Một nơi để bạn quyết định |

## Ba đề xuất cho mỗi chỗ lệch

| Đề xuất | Khi nào |
|---------|---------|
| Đưa vào code | Thay đổi tay là đúng và cần giữ |
| Quay lại theo code | Thay đổi tay là sai hoặc chỉ tạm thời |
| Hỏi người sở hữu | Không rõ vì sao có thay đổi |

## Ví dụ

```text
Chạy workflow drift-detection. Môi trường: prod. Phạm vi: toàn bộ stack network.
```

Điều bạn nhận được: ví dụ, một security group có thêm rule mở cổng 5432 cho một dải IP
văn phòng, do một user tạo tay 3 ngày trước theo CloudTrail. Security đánh dấu high; đề xuất
"hỏi người sở hữu", và nếu cần giữ thì đưa vào code với dải IP hẹp nhất có thể.
