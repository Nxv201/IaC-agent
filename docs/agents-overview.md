# Tổng quan các agent

Các agent được chia thành 5 nhóm. Mỗi quyết định hoặc mỗi loại file chỉ có **một agent
sở hữu**; các agent khác chỉ review hoặc đề xuất. Nhờ vậy hai agent không sửa chồng lên
nhau và bạn luôn biết hỏi ai.

## Bản đồ vai trò

| Nhóm | Agent | Trả lời câu hỏi | Quyền |
|------|-------|-----------------|-------|
| Điều phối | `platform-lead` | "Việc này cần những ai, theo thứ tự nào?" | L0 |
| Điều phối | `change-gatekeeper` | "Thay đổi này đã đủ điều kiện để apply chưa?" | L0, có quyền chặn |
| Thiết kế | `cloud-architect` | "Nên xây cái gì, và vì sao?" | L0 |
| Xây dựng | `iac-engineer` | "Viết code hạ tầng thế nào, plan ra sao?" | L1 |
| Xây dựng | `k8s-platform-engineer` | "Trong cluster cần những manifest nào?" | L1 |
| Xây dựng | `cicd-engineer` | "Commit đi tới người dùng bằng đường nào?" | L1 |
| Vận hành | `sre-engineer` | "Dịch vụ có đủ tin cậy không, đo bằng gì?" | L1 |
| Vận hành | `incident-commander` | "Đang có sự cố, làm gì trước?" | L0 |
| Quản trị | `cloud-security-engineer` | "Thay đổi này có an toàn không?" | L0, có quyền chặn |
| Quản trị | `secops-engineer` | "Cảnh báo này có phải bị tấn công thật không?" | L0 |
| Quản trị | `finops-analyst` | "Việc này tốn bao nhiêu tiền?" | L0 |
| Quản trị | `cloud-governance-engineer` | "Luật của tổ chức đã thành code và được tuân thủ chưa?" | L1 |
| Xây dựng | `developer-platform-engineer` | "Dev tạo service mới nhanh và đúng chuẩn bằng cách nào?" | L1 |
| Vận hành | `cloud-ops-engineer` | "Máy ảo đã được vá và cấu hình đúng chưa?" | L1 |
| Xây dựng | `mlops-engineer` | "Model chạy ở đâu, trên GPU nào, tốn bao nhiêu?" | L1 |

Bốn agent cuối thuộc đợt 3: chỉ cần khi bạn có nhiều account, nhiều nhóm dev, nhiều EC2,
hoặc workload ML.

## Workflows

Các luồng dưới đây đã được viết thành workflow có cổng kiểm tra ở mỗi bước. Xem [docs/workflows/](workflows/README.md).

## Luồng một thay đổi hạ tầng

```text
platform-lead
  └─> cloud-architect          (chỉ khi đổi topology: cần ADR)
        └─> iac-engineer / k8s-platform-engineer   (viết code, chạy plan)
              ├─> cloud-security-engineer          (xét nội dung: có an toàn không)
              └─> finops-analyst                   (tốn bao nhiêu)
                    └─> change-gatekeeper          (xét quy trình: đủ bước chưa)
                          ├─ PASS, non-prod  -> bạn chạy lệnh apply
                          ├─ PASS, prod      -> bạn duyệt rồi chạy lệnh apply
                          └─ BLOCKED         -> quay lại agent viết code để sửa
```

Vì sao lại có hai agent "chặn" (security và gatekeeper)? Security trả lời câu hỏi **nội
dung** ("mở cổng 22 ra Internet là nguy hiểm"). Gatekeeper trả lời câu hỏi **quy trình**
("đã có plan, rollback, blast radius và kết luận của security chưa"). Tách ra để mỗi agent
làm một việc và làm kỹ.

## Luồng khi có sự cố

```text
cảnh báo / người dùng báo lỗi
  └─> incident-commander   (mức độ, dòng thời gian, đề xuất giảm thiểu)
        ├─> secops-engineer  (nếu có dấu hiệu bảo mật)
        └─> bạn chạy lệnh giảm thiểu
              └─> postmortem -> sre-engineer nhận các việc cần làm tiếp
```

## Các ranh giới dễ nhầm

| Câu hỏi | Agent đúng |
|---------|-----------|
| Tạo cluster EKS, node group | `iac-engineer` |
| Cài ingress controller, deploy service vào cluster | `k8s-platform-engineer` |
| Pipeline build image và cập nhật tag trong repo GitOps | `cicd-engineer` |
| Ngưỡng canary dựa trên metric nào | `sre-engineer` |
| Review IAM policy trong PR | `cloud-security-engineer` |
| GuardDuty báo hành vi lạ lúc 2 giờ sáng | `secops-engineer` |
| Ai điều phối khi sự cố bảo mật đã xác nhận | `incident-commander` (secops lo phần điều tra) |
| Chọn RDS Multi-AZ hay Aurora | `cloud-architect` (finops cho con số) |
| Viết luật "mọi bucket phải mã hóa" cho cả tổ chức | `cloud-governance-engineer` |
| Review một bucket cụ thể trong PR có mã hóa chưa | `cloud-security-engineer` |
| Tạo ASG, launch template | `iac-engineer` |
| Vá hệ điều hành, dựng AMI mới | `cloud-ops-engineer` |
| Template "tạo service mới trong 1 lệnh" | `developer-platform-engineer` |
| Node pool GPU, serving model | `mlops-engineer` (iac và k8s-platform triển khai) |

Chi tiết từng agent nằm trong thư mục [`agents/`](../agents).
