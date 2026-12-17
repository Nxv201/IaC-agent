# Nền tảng cho developer (IDP) và golden path

## Vấn đề cần giải quyết

Muốn đưa một service mới lên chạy, developer thường phải tự lo: tạo repo, viết Dockerfile,
viết manifest Kubernetes, viết pipeline, xin IAM role, thêm cảnh báo, đăng ký vào Argo CD…
Mỗi nhóm làm một kiểu, mất vài ngày, và hay quên bước bảo mật hoặc giám sát.

**Internal Developer Platform (IDP)** gom tất cả thành một sản phẩm nội bộ: developer điền
vài thông tin, nền tảng sinh ra mọi thứ đã đúng chuẩn.

## Golden path (con đường trải nhựa)

Golden path là **cách được khuyến nghị và dễ nhất** để làm một việc, ví dụ "tạo một API
mới chạy trên EKS". Nó:

- **Không bắt buộc:** nhóm có nhu cầu đặc biệt vẫn được đi đường riêng.
- **Nhưng dễ nhất:** đi đường trải nhựa nhanh hơn và ít việc hơn, nên phần lớn mọi người tự chọn nó.
- **Đúng chuẩn sẵn:** cái gì sinh ra cũng đã có tag, probe, giới hạn tài nguyên, cảnh báo SLO, OIDC trong CI.

Ý tưởng: thay vì ép buộc bằng luật, ta làm cho việc đúng trở thành việc dễ.

## Các thành phần thường gặp

| Thành phần | Ví dụ | Tác dụng |
|-----------|-------|---------|
| Template / scaffolder | Backstage Software Templates, cookiecutter | Sinh repo mới từ mẫu |
| Service catalog | Backstage catalog (`catalog-info.yaml`) | Biết service nào của ai, phụ thuộc vào gì, dashboard ở đâu |
| Khối xây dựng có phiên bản | Module Terraform, Helm chart, pipeline template | Template chỉ ghép lại, không chép code |
| Tài liệu | Hướng dẫn cho từng golden path | Người mới tự làm được |

## Platform as a product

Người dùng của nền tảng là developer. Vì vậy đo nó như đo một sản phẩm:

- **Thời gian từ lúc dùng template tới lần deploy đầu tiên lên dev.**
- **Số bước thủ công còn lại.**
- Developer có hài lòng không, họ có tự chọn golden path không.

## Agent áp dụng thế nào

`developer-platform-engineer` thiết kế golden path và template, nhưng **không tự viết các
khối gốc**: module Terraform là của `iac-engineer`, chart và add-on là của
`k8s-platform-engineer`, pipeline là của `cicd-engineer`, luật là của
`cloud-governance-engineer`. Nó ghép các khối đó lại, render thử một service mẫu, chạy
kiểm tra policy trên kết quả, rồi viết hướng dẫn trong `docs/`.
