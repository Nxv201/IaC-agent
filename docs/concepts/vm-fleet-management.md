# Quản lý máy ảo: AMI, vá lỗi, cấu hình

Container và serverless giảm việc quản lý máy chủ, nhưng nhiều hệ thống vẫn chạy trên EC2.
Bài này giải thích cách giữ một "đội" máy ảo luôn được vá, đồng nhất và dễ thay thế.

## Thú cưng và gia súc (pets vs cattle)

| | Thú cưng | Gia súc |
|--|---------|---------|
| Cách đối xử | Mỗi máy có tên, được chăm sóc riêng, sửa tay khi hỏng | Máy giống hệt nhau, hỏng thì thay máy mới |
| Vá lỗi | Đăng nhập vào từng máy để vá | Dựng image mới đã vá, thay dần máy cũ |
| Rủi ro | Mỗi máy lệch một kiểu, khó dựng lại | Đồng nhất, dựng lại dễ |

Mục tiêu là đối xử với máy như gia súc càng nhiều càng tốt.

## Golden AMI

AMI (Amazon Machine Image) là ảnh đĩa để khởi tạo máy EC2. **Golden AMI** là ảnh đã được
cài sẵn hệ điều hành đã vá, agent giám sát, cấu hình bảo mật chuẩn. Dựng tự động bằng
EC2 Image Builder hoặc Packer, định kỳ (ví dụ hằng tuần) hoặc khi có lỗ hổng nghiêm trọng.

## Thay thế thay vì vá tại chỗ

Với máy nằm trong Auto Scaling group: dựng AMI mới → cập nhật launch template → dùng
**instance refresh** để thay dần máy cũ bằng máy mới. Có vấn đề thì quay lại AMI cũ.

Chỉ vá tại chỗ (bằng SSM Patch Manager hoặc Ansible) cho những máy không thể thay thế, và
nên ghi rõ vì sao.

## Vá theo đợt (waves)

Không bao giờ vá tất cả cùng lúc. Một bản vá lỗi có thể làm sập mọi máy cùng một lúc.

```text
Đợt 0: 1 máy canary  ->  kiểm tra sức khỏe
Đợt 1: phần còn lại của non-prod  ->  kiểm tra
Đợt 2..n: prod, từng nhóm nhỏ, không quá một AZ mỗi lần  ->  kiểm tra giữa các đợt
Điều kiện dừng: health check trượt, tỷ lệ lỗi tăng
```

## Quản lý cấu hình

| Công cụ | Cách hoạt động |
|---------|----------------|
| Ansible | Playbook mô tả trạng thái mong muốn; `--check --diff` để xem trước |
| AWS Systems Manager | SSM document, State Manager giữ cấu hình, Patch Manager quét và vá, Session Manager thay cho SSH |

Truy cập máy qua **Session Manager** thay vì SSH: không cần mở cổng 22, không cần quản lý
key, và mọi phiên đều được ghi log.

## Agent áp dụng thế nào

`cloud-ops-engineer` kiểm kê máy (OS, tuổi AMI, mức tuân thủ bản vá), chọn thay thế hay vá
tại chỗ, viết công thức AMI hoặc playbook, và lập kế hoạch vá theo đợt kèm điều kiện dừng và
cách rollback. Việc vá thật, reboot và instance refresh trên prod là của bạn, trong khung
giờ bảo trì. Mức ưu tiên của từng lỗ hổng do `secops-engineer` đưa ra.

Lưu ý: `templates/settings.json` chặn toàn bộ lệnh `ansible-playbook`, kể cả chế độ
`--check`. Nếu muốn agent tự chạy check mode, bạn cần nới quy tắc đó.
