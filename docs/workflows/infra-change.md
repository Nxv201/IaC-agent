# Workflow thay đổi hạ tầng (infra-change)

Dùng cho **mọi** thay đổi trên AWS hoặc trong Kubernetes, từ việc nhỏ như thêm một tag
tới việc lớn như tạo database mới.

```text
1 Xác định phạm vi → 2 Thiết kế (nếu cần) → 3 Viết code và plan → 4 Review song song
→ 5 Cổng kiểm tra → 6 Bạn apply → 7 Xác minh
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Xác định phạm vi: thay đổi AWS hay trong cluster, môi trường nào, có đổi topology không | platform-lead | Nhầm môi trường là lỗi nguy hiểm nhất. Agent kiểm tra bằng ít nhất hai dấu hiệu (account ID, workspace, kube context, tag) |
| 2 | Thiết kế và ADR, chỉ khi đổi topology (VPC, region, kho dữ liệu, điểm vào public mới) | cloud-architect | Thay đổi cấu trúc rất khó đảo ngược; cần ghi lại lý do và phương án đã loại |
| 3 | Viết code tối thiểu, lint, quét, chạy plan; ghi blast radius và rollback | iac-engineer hoặc k8s-platform-engineer | [Plan](../concepts/plan-vs-apply.md) cho thấy chính xác điều gì sẽ xảy ra trước khi nó xảy ra |
| 4 | Review song song: bảo mật, chi phí, policy | cloud-security-engineer, finops-analyst, cloud-governance-engineer | Ba góc nhìn độc lập, chạy cùng lúc để không chậm |
| 5 | Cổng kiểm tra: đọc chính plan và kết luận của bước 4 | change-gatekeeper | Một nơi duy nhất quyết định "đủ điều kiện chưa", dựa trên bằng chứng |
| 6 | Chạy lệnh apply hoặc merge PR GitOps | **Bạn** | Agent chỉ ở mức L1; con người giữ quyền thay đổi hệ thống thật |
| 7 | Plan lại (phải không còn thay đổi), kiểm tra sức khỏe dịch vụ | iac / k8s-platform, sre-engineer | Xác nhận cái đã apply đúng là cái đã review, và dịch vụ vẫn khỏe |

## Các cổng có thể dừng workflow

- Không xác định chắc môi trường → hỏi lại bạn.
- Plan có `replace` hoặc `delete` chưa được giải thích → quay lại bước 3.
- Security trả `BLOCK` hoặc policy ở chế độ deny bị vi phạm → quay lại bước 3.
- Thiếu rollback hoặc blast radius trên staging / prod → gatekeeper `BLOCKED`.
- Đích là prod, hoặc có thao tác phá hủy → gatekeeper `NEEDS_APPROVAL`: bạn phải duyệt.

## Khi nào bỏ qua bước 2

Phần lớn thay đổi (đổi kích thước, thêm biến môi trường, thêm bucket trong thiết kế có sẵn)
không đổi topology, nên đi thẳng từ bước 1 sang bước 3.

## Ví dụ

```text
Chạy workflow infra-change. Môi trường: prod.
Bật Multi-AZ cho RDS instance orders-db.
```

Điều bạn nhận được: plan cho thấy đây là `update` tại chỗ (không `replace`); AWS chuyển
sang Multi-AZ không cần dừng database nhưng có thể làm tăng độ trễ trong lúc đồng bộ; chi phí database tăng khoảng gấp đôi; security PASS;
gatekeeper `NEEDS_APPROVAL` (vì là prod) kèm lệnh apply và gợi ý chạy trong khung giờ bảo trì.
