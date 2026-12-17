# Bắt đầu nhanh

> Trang này dành cho Claude Code. Dùng GitHub Copilot? Xem [Dùng với GitHub Copilot](copilot.md).

## 1. Cài agent

Agent là các file Markdown. Claude Code đọc chúng từ thư mục `agents`:

```bash
# Dùng cho mọi dự án trên máy
mkdir -p ~/.claude/agents
cp -r agents/* ~/.claude/agents/

# Hoặc chỉ cho một dự án hạ tầng cụ thể
mkdir -p .claude/agents
cp -r agents/* .claude/agents/
```

**Bắt buộc cài cả skills** (bước dưới): luật chung của mọi agent (mức quyền, Iron Laws, khung trả lời) nằm trong skill `iac-preamble`, và workflow cũng là skill.

Cài skills: luật chung `iac-preamble`, các workflow `iac-*` và gói kiến thức Terraform, EKS, IAM…:

```bash
mkdir -p ~/.claude/skills
cp -r skills/* ~/.claude/skills/
```

Xem [Skills](skills/README.md) để hiểu skill là gì và cách gọi.

## 2. Bật lớp bảo vệ lệnh

Gộp nội dung `templates/settings.json` vào `.claude/settings.json` của dự án. File này
chặn các lệnh làm thay đổi hạ tầng thật (`terraform apply`, `kubectl delete`…) và cho phép
các lệnh chỉ đọc hoặc plan. Xem lý do ở [Mức quyền L0 đến L4](concepts/permission-levels.md).

## 3. Chuẩn bị credential chỉ đọc

Agent cần đọc được AWS để chạy `terraform plan` hoặc tạo change set. Hãy dùng một role
**chỉ đọc** (ví dụ policy `ReadOnlyAccess`, hoặc hẹp hơn), đăng nhập qua AWS SSO:

```bash
aws sso login --profile readonly-dev
export AWS_PROFILE=readonly-dev
```

Không đưa access key vào chat hay vào file trong repo.

## 4. Gọi agent

Trong Claude Code, bạn có thể nhắc tên agent trong câu hỏi, hoặc để Claude tự chọn dựa
trên mô tả của agent. Cách chắc chắn nhất là bắt đầu bằng `platform-lead`: nó sẽ phân
loại yêu cầu và gọi đúng agent.

### Ví dụ thường dùng

**Tạo một bucket S3 mới cho log (môi trường dev)**

```text
Dùng agent platform-lead. Môi trường: dev.
Tôi cần một S3 bucket lưu log ứng dụng, giữ 90 ngày rồi xóa, mã hóa KMS.
Code Terraform nằm ở infra/terraform/dev.
```

Luồng xảy ra: `platform-lead` → `iac-engineer` viết code và chạy plan →
`cloud-security-engineer` kiểm tra policy bucket → `finops-analyst` ước tính chi phí →
`change-gatekeeper` trả `PASS` kèm lệnh apply để bạn tự chạy.

**Review một PR Terraform**

```text
Dùng agent iac-engineer ở chế độ review. Môi trường: prod.
Review PR này: thay đổi instance type của RDS từ db.r6g.large sang db.r6g.xlarge.
```

Agent sẽ chạy plan, cho biết RDS có bị `replace` hay chỉ `update` tại chỗ, thời gian
gián đoạn dự kiến và cách rollback.

**Kiểm tra drift**

```text
Dùng agent iac-engineer. Môi trường: staging.
Kiểm tra drift của stack network trong infra/terraform/staging/network.
```

**Triển khai một service mới lên EKS**

```text
Dùng agent k8s-platform-engineer. Môi trường: dev.
Viết manifest cho service orders-api (image ở ECR, port 8080, 2 replica),
thêm vào ứng dụng Argo CD hiện có.
```

**Có sự cố**

```text
Dùng agent incident-commander. Môi trường: prod.
Từ 14:05 (giờ Việt Nam), tỷ lệ lỗi 5xx của checkout-api tăng lên 12%.
```

**Kiểm toán chi phí tháng**

```text
Dùng agent finops-analyst. Kiểm toán chi phí tháng 2026-11 cho tất cả môi trường.
```

**Cảnh báo GuardDuty**

```text
Dùng agent secops-engineer. Môi trường: prod.
GuardDuty báo UnauthorizedAccess:IAMUser/InstanceCredentialExfiltration.OutsideAWS,
finding id ...
```

**Thêm luật cho cả tổ chức**

```text
Dùng agent cloud-governance-engineer.
Tôi muốn mọi S3 bucket bắt buộc mã hóa và chặn public. Viết policy, chạy ở chế độ audit trước.
```

**Vá lỗ hổng hệ điều hành trên EC2**

```text
Dùng agent cloud-ops-engineer. Môi trường: prod.
CVE-xxxx-yyyy ảnh hưởng OpenSSL trên các máy Amazon Linux 2023 trong ASG web-asg. Lập kế hoạch vá theo đợt.
```

**Chuẩn hóa cách tạo service mới**

```text
Dùng agent developer-platform-engineer.
Tạo golden path cho API Node.js chạy trên EKS: repo mẫu, pipeline, manifest, cảnh báo SLO mặc định.
```

**Đưa model lên production**

```text
Dùng agent mlops-engineer. Môi trường: staging.
Model 7B tham số, cần p95 dưới 800 ms, khoảng 20 request/giây giờ cao điểm. Chọn hạ tầng serving và ước tính chi phí GPU.
```

### Dùng workflow cho việc lặp lại

Với những việc có quy trình cố định, gọi workflow thay vì từng agent. Gõ lệnh `/iac-<tên>`
hoặc chỉ cần mô tả bằng lời, Claude sẽ tự chọn workflow:

```text
/iac-infra-change Môi trường: dev. Thêm SQS queue order-events với dead-letter queue.
```

```text
Chạy workflow infra-change. Môi trường: dev.
Thêm SQS queue order-events với dead-letter queue.
```

```text
Chạy workflow cost-audit cho tháng 2026-11.
```

Danh sách và giải thích: [docs/workflows/](workflows/README.md).

### Khi cần chọn giữa nhiều phương án

```text
/iac-multi-review Môi trường: prod. Nên dùng RDS Proxy, PgBouncer hay tăng cỡ instance để xử lý thiếu kết nối DB?
Ràng buộc: ngân sách thêm tối đa 100 USD/tháng, đội 2 người, SLO 99.9%.
```

Nhiều agent (kiến trúc, bảo mật, chi phí, độ tin cậy, vận hành) chấm điểm song song và độc lập,
phản biện chéo chỗ bất đồng, rồi trả về ma trận đánh đổi và ADR khuyến nghị. Xem
[cơ chế phối hợp](concepts/multi-agent-collaboration.md).

## 5. Đọc kết quả

Mọi agent trả về cùng một khung (xem `skills/iac-preamble/SKILL.md`):

| Trường | Ý nghĩa |
|--------|---------|
| `status` | `DONE`, `DONE_WITH_CONCERNS`, `NEEDS_CONTEXT` (thiếu thông tin), `NEEDS_APPROVAL` (chờ bạn duyệt), `BLOCKED` (bị chặn) |
| `blast_radius` | Nếu hỏng thì cái gì bị ảnh hưởng, ai bị ảnh hưởng |
| `rollback_plan` | Cách quay lại trạng thái cũ |
| `cost_delta` | Chi phí tăng hoặc giảm mỗi tháng |
| `commands_for_human` | Lệnh bạn cần tự chạy (apply, xóa, cô lập…) |

Khi thấy `commands_for_human`, hãy đọc kỹ môi trường mà lệnh nhắm tới trước khi chạy.
