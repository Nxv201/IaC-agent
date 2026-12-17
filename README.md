# IaC Agent

Bộ agent cho Claude Code (và GitHub Copilot) phục vụ công việc DevOps, SRE và cloud, lấy cảm hứng từ
[nv-minh/Engineer-team](https://github.com/nv-minh/Engineer-team). Trọng tâm hiện tại là AWS,
Terraform, CloudFormation và Kubernetes (EKS) với GitOps.

## Chế độ hoạt động hiện tại

Agent **chỉ sinh code, đề xuất và chạy plan / dry-run** (mức quyền L1). Mọi lệnh apply,
deploy hay xóa đều được agent soạn sẵn trong `commands_for_human` để con người tự chạy.
Chi tiết mức quyền L0 đến L4 và các Iron Laws nằm trong
[`skills/iac-preamble/SKILL.md`](skills/iac-preamble/SKILL.md).

## Agent

### Đợt 1

| Agent | Gọi bằng | Vai trò | Quyền |
|-------|----------|---------|-------|
| [platform-lead](agents/platform-lead.md) | `iac-agent:platform-lead` | Điểm vào, phân loại yêu cầu, chọn agent, gộp kết quả | L0 |
| [change-gatekeeper](agents/change-gatekeeper.md) | `iac-agent:change-gatekeeper` | Xét quy trình của mọi thay đổi trước khi apply | L0, có quyền chặn |
| [cloud-architect](agents/cloud-architect.md) | `iac-agent:cloud-architect` | Thiết kế kiến trúc, ADR | L0 |
| [iac-engineer](agents/iac-engineer.md) | `iac-agent:iac-engineer` | Terraform, CloudFormation, script; plan và drift | L1 |
| [k8s-platform-engineer](agents/k8s-platform-engineer.md) | `iac-agent:k8s-platform-engineer` | Mọi thứ bên trong cluster, qua GitOps | L1 |
| [cloud-security-engineer](agents/cloud-security-engineer.md) | `iac-agent:cloud-security-engineer` | Review bảo mật trước khi thay đổi | L0, có quyền chặn |
| [sre-engineer](agents/sre-engineer.md) | `iac-agent:sre-engineer` | SLO, cảnh báo, runbook, production readiness, DR | L1 |
| [incident-commander](agents/incident-commander.md) | `iac-agent:incident-commander` | Điều phối sự cố, đề xuất giảm thiểu, postmortem | L0 |

### Đợt 2

| Agent | Gọi bằng | Vai trò | Quyền |
|-------|----------|---------|-------|
| [cicd-engineer](agents/cicd-engineer.md) | `iac-agent:cicd-engineer` | Pipeline build, test, quét, ký artifact, chiến lược phát hành | L1 |
| [finops-analyst](agents/finops-analyst.md) | `iac-agent:finops-analyst` | Ước tính chi phí của plan, kiểm toán chi phí, rightsizing | L0 |
| [secops-engineer](agents/secops-engineer.md) | `iac-agent:secops-engineer` | Phân loại cảnh báo bảo mật, điều tra, đề xuất cô lập | L0 |

### Đợt 3

| Agent | Gọi bằng | Vai trò | Quyền |
|-------|----------|---------|-------|
| [cloud-governance-engineer](agents/cloud-governance-engineer.md) | `iac-agent:cloud-governance-engineer` | Policy as code, landing zone, chuẩn tag, báo cáo tuân thủ | L1 |
| [developer-platform-engineer](agents/developer-platform-engineer.md) | `iac-agent:developer-platform-engineer` | Template dịch vụ, golden path, service catalog | L1 |
| [cloud-ops-engineer](agents/cloud-ops-engineer.md) | `iac-agent:cloud-ops-engineer` | AMI chuẩn, vá hệ điều hành theo đợt, quản lý cấu hình máy ảo | L1 |
| [mlops-engineer](agents/mlops-engineer.md) | `iac-agent:mlops-engineer` | Hạ tầng GPU, huấn luyện, model serving, kiểm soát chi phí GPU | L1 |

## Workflows

Kịch bản nhiều agent cho các việc lặp lại, viết dưới dạng **skill của Claude Code** tên `iac-<tên>` trong [`skills/`](workflows/README.md): `infra-change`, `incident-response`, `drift-detection`, `cost-audit`, `security-review`, `new-service-onboarding`; nhóm SRE: `observability-setup`, `slo-definition`, `alert-tuning`, `postmortem`, `capacity-review`; và **`multi-review`** để nhiều agent cùng đánh giá các phương án. Gọi bằng `/iac-<tên>` (ví dụ `/iac-infra-change dev: thêm SQS queue`) hoặc chỉ cần mô tả việc bằng lời, Claude tự chọn workflow phù hợp. Giải thích tiếng Việt: [docs/workflows/](docs/workflows/README.md).

### Các agent phối hợp thế nào

Phiên chính của Claude Code là **người điều phối**: chạy workflow, gọi từng agent như một subagent (các bước review độc lập chạy song song), tự kiểm tra cổng, cho các agent phản biện chéo khi bất đồng, rồi nhờ `platform-lead` tổng hợp thành quyết định có ma trận đánh đổi. Chi tiết và lý thuyết: [docs/concepts/multi-agent-collaboration.md](docs/concepts/multi-agent-collaboration.md).

## Skills

Gói kiến thức theo nền tảng trong [`skills/`](skills/), agent đọc khi cần: `terraform-aws`, `cloudformation`, `eks-gitops`, `aws-iam-security`, `aws-networking`, `observability`, `aws-cost-optimization`; nhóm SRE: `prometheus-promql`, `alertmanager-alerting`, `grafana-dashboards`, `slo-engineering`, `runbooks-oncall-postmortem`, `capacity-load-testing`. Giải thích cho người mới ở [docs/skills](docs/skills/README.md).

## Luồng một thay đổi hạ tầng

```
platform-lead → cloud-architect (nếu đổi topology) → iac-engineer / k8s-platform-engineer
  → plan → cloud-security-engineer + finops-analyst → change-gatekeeper → con người apply
```

## Demo: học qua một dự án

[`examples/demo-shop`](examples/demo-shop/README.md) đi qua cả vòng đời hạ tầng của một API nhỏ: cài agent trên Windows,
sinh Terraform VPC/EKS/RDS và chạy `plan` không cần tài khoản AWS, đưa service lên EKS bằng Argo CD, dựng Prometheus/Grafana và SLO,
rồi giả lập sự cố và viết postmortem. Mỗi bước có prompt, kết quả mẫu và giải thích tiếng Việt.

## Tài liệu

Người mới bắt đầu nên đọc [docs/](docs/README.md): khái niệm nền (plan và apply, GitOps, SLO, FinOps, SecOps…), ví dụ gọi agent và bản đồ vai trò.

## Cài đặt

Sao chép agent và skill (gồm cả workflow và luật chung `iac-preamble`) vào thư mục Claude Code của bạn (toàn máy hoặc theo dự án):

```bash
# Toàn máy
mkdir -p ~/.claude/agents
cp -r agents/* ~/.claude/agents/
mkdir -p ~/.claude/skills
cp -r skills/* ~/.claude/skills/

# Hoặc theo dự án
mkdir -p .claude/agents
cp -r agents/* .claude/agents/
mkdir -p .claude/skills
cp -r skills/* .claude/skills/
```

### Lớp bảo vệ bằng quyền của Claude Code

[`templates/settings.json`](templates/settings.json) chặn các lệnh làm thay đổi hạ tầng
(`terraform apply/destroy`, `kubectl apply/delete`, `helm upgrade`, `aws cloudformation execute-change-set`…)
và cho phép các lệnh chỉ đọc hoặc plan. Gộp nội dung vào `~/.claude/settings.json` hoặc
`.claude/settings.json` của dự án.

Danh sách chặn là lưới an toàn, không đầy đủ: nó không bao phủ hết các lệnh `aws ... delete-*`.
Lớp bảo vệ chính vẫn là credential AWS **chỉ đọc** cho phiên chạy agent.

## Dùng với GitHub Copilot

Có bản cho **GitHub Copilot** (VS Code chế độ Agent, Copilot CLI, Copilot cloud agent) trong [`copilot/`](copilot/README.md):
custom agent `.github/agents/*.agent.md`, skill và workflow `.github/skills/`, luật L1 luôn nạp và hook `iac-guard`
chặn apply / delete. Bản này được **sinh tự động** từ `agents/`, `skills/` và `templates/settings.json` bằng
`python3 scripts/build-copilot.py` (CI kiểm tra đồng bộ), nên cách dùng với Claude Code giữ nguyên.

```bash
bash scripts/install-copilot.sh ~/code/du-an-ha-tang          # Windows: scripts\install-copilot.ps1
```

Hướng dẫn cài, gọi agent và giới hạn của lớp bảo vệ: [docs/copilot.md](docs/copilot.md).

## Tài liệu thiết kế vai trò

Bản thiết kế đầy đủ 15 vai trò, ranh giới và mức quyền được thống nhất trước khi viết repo này.
