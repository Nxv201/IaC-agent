# Workflows: kịch bản nhiều agent

Một **workflow** là kịch bản cố định cho một việc lặp lại, ví dụ "thay đổi hạ tầng" hay
"xử lý sự cố". Thay vì bạn phải nhớ gọi agent nào trước, agent nào sau, workflow quy định
sẵn từng **giai đoạn**: agent nào làm, nhận gì, trả gì, và một **cổng kiểm tra** (gate)
phải qua trước khi sang giai đoạn tiếp.

## Vì sao cần workflow

- **Người mới không bỏ sót bước:** ví dụ quên review bảo mật trước khi apply.
- **Kết quả giống nhau mỗi lần:** cùng một việc, cùng một chuỗi kiểm tra.
- **Dừng đúng chỗ:** cổng nào trượt thì dừng, báo rõ trượt ở đâu và ai sửa.
- **Tiếp tục được:** sau mỗi giai đoạn có "state snapshot" ghi lại đang ở đâu.

## Quy tắc chung

- Mọi agent tối đa **L1**: không apply, không deploy, không xóa, không cô lập. Lệnh cần quyền cao hơn được gom vào `commands_for_human` để bạn chạy.
- Cổng trượt thì workflow dừng; không nhảy cóc giai đoạn.

## Các workflow

| Workflow | Gọi bằng | Dùng khi | Giải thích |
|----------|----------|----------|------------|
| infra-change | `/iac-infra-change` | Mọi thay đổi tài nguyên AWS hoặc Kubernetes | [Đọc](infra-change.md) |
| incident-response | `/iac-incident-response` | Có cảnh báo hoặc người dùng báo lỗi | [Đọc](incident-response.md) |
| drift-detection | `/iac-drift-detection` | Kiểm tra định kỳ hạ tầng có khớp code | [Đọc](drift-detection.md) |
| cost-audit | `/iac-cost-audit` | Rà soát chi phí hằng tháng | [Đọc](cost-audit.md) |
| security-review | `/iac-security-review` | Rà soát bảo mật định kỳ | [Đọc](security-review.md) |
| new-service-onboarding | `/iac-new-service-onboarding` | Đưa một service mới lên production | [Đọc](new-service-onboarding.md) |

### Workflow cho SRE

| Workflow | Gọi bằng | Dùng khi | Giải thích |
|----------|----------|----------|------------|
| observability-setup | `/iac-observability-setup` | Dựng Prometheus, Alertmanager, Grafana | [Đọc](observability-setup.md) |
| slo-definition | `/iac-slo-definition` | Đặt SLO và cảnh báo burn rate cho một service | [Đọc](slo-definition.md) |
| alert-tuning | `/iac-alert-tuning` | Bị gọi quá nhiều, hoặc định kỳ 2–4 tuần | [Đọc](alert-tuning.md) |
| postmortem | `/iac-postmortem` | Sau sự cố lớn | [Đọc](postmortem.md) |
| capacity-review | `/iac-capacity-review` | Mỗi quý hoặc trước đợt cao điểm | [Đọc](capacity-review.md) |

### Chọn giữa nhiều phương án

| Workflow | Gọi bằng | Dùng khi | Giải thích |
|----------|----------|----------|------------|
| multi-review | `/iac-multi-review` | Có nhiều cách làm và cần chọn cách tốt nhất với nguồn lực cụ thể | [Đọc](multi-review.md) |

Thứ tự nên dùng khi mới bắt đầu: observability-setup → slo-definition (từng service) → alert-tuning (định kỳ); postmortem và capacity-review khi cần.

Định nghĩa đầy đủ (cho agent đọc) là các skill `skills/iac-<tên>/SKILL.md`, danh sách ở [`workflows/README.md`](../../workflows/README.md).

## Cách gọi

Mỗi workflow là một **skill** của Claude Code, nên có hai cách gọi:

```text
/iac-infra-change Môi trường: staging. Tăng số node tối đa của node group general trong cluster eks-staging từ 6 lên 10.
```

```text
Môi trường staging: tăng số node tối đa của node group general trong eks-staging từ 6 lên 10.
```

Cách thứ hai không cần nhớ tên lệnh: Claude đọc mô tả của các skill và tự chọn `iac-infra-change`.
Bạn chỉ giao việc **một lần**. Sau đó phiên chính của Claude Code tự chạy từng giai đoạn: gọi
`platform-lead` lập kế hoạch, gọi các agent chuyên môn như subagent (review chạy song song), tự
kiểm tra từng cổng, và chỉ dừng lại hỏi bạn ở cổng cần người duyệt hoặc khi một cổng trượt.
Xem [các agent phối hợp thế nào](../concepts/multi-agent-collaboration.md).

## Workflow gọi lẫn nhau

Nhiều workflow kết thúc bằng việc chuyển tiếp: một lỗi tìm thấy trong security-review,
drift-detection hay cost-audit sẽ trở thành một thay đổi đi qua **infra-change**. Dấu hiệu
bị tấn công thật thì chuyển sang **incident-response** ngay lập tức.
