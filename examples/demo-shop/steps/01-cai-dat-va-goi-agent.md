# Bước 1: Cài đặt và gọi agent đầu tiên

Mục tiêu: có Claude Code chạy trên Windows, bộ agent `iac-agent` được cài vào thư mục demo,
và bạn gọi thử `platform-lead` để thấy agent làm việc thế nào.

## 1. Chọn môi trường trên Windows

| Cách | Khi nào chọn | Ghi chú |
|------|--------------|---------|
| **WSL 2 + Ubuntu (khuyên dùng)** | Làm việc với Terraform, kubectl, script bash | Công cụ DevOps chạy tự nhiên nhất trên Linux; Claude Code hỗ trợ sandbox trong WSL 2 |
| Windows gốc + Git Bash | Không bật được WSL | Cần cài Git for Windows để Claude Code dùng Bash; một số script cần chỉnh đường dẫn |

### Cách A: WSL 2 (khuyên dùng)

Mở **PowerShell (Run as Administrator)**:

```powershell
wsl --install -d Ubuntu
```

Khởi động lại máy, mở **Ubuntu** từ Start menu, đặt user/password Linux. Từ đây mọi lệnh đều gõ trong cửa sổ Ubuntu.

```bash
sudo apt update && sudo apt install -y git curl unzip jq python3 python3-yaml
# Cài Claude Code (bản cài gốc, tự cập nhật)
curl -fsSL https://claude.ai/install.sh | bash
claude --version
```

> Đặt code trong ổ Linux (`~/code/...`), **không** đặt trong `/mnt/c/...`: truy cập ổ Windows từ WSL chậm hơn nhiều.

### Cách B: Windows gốc

1. Cài [Git for Windows](https://git-scm.com/downloads/win) (có Git Bash).
2. Mở PowerShell và chạy `irm https://claude.ai/install.ps1 | iex`, sau đó mở cửa sổ mới, chạy `claude --version`.
3. Chạy các lệnh trong tài liệu này trong **Git Bash**.

Hướng dẫn chính thức và cách sửa lỗi cài đặt: [Claude Code setup](https://code.claude.com/docs/en/setup).
Claude Code cần tài khoản Pro, Max, Team, Enterprise hoặc Console; lần đầu chạy `claude` sẽ mở trình duyệt để đăng nhập.

## 2. Lấy repo và cài agent vào demo

```bash
mkdir -p ~/code && cd ~/code
git clone https://github.com/Nxv201/IaC-agent.git
cd IaC-agent/examples/demo-shop
bash scripts/setup-claude.sh
```

Kết quả:

```text
Đã tạo .claude/settings.json từ templates/settings.json
Agent:    15 file
Workflow: 12 skill (/iac-...)
Skill:    27 thư mục (gồm workflow, luật chung và kiến thức)
Xong. Chạy 'claude' trong thư mục examples/demo-shop.
```

**Vì sao cài theo dự án (`.claude/` trong demo) thay vì toàn máy (`~/.claude/`)?** Bạn thử nghiệm mà
không ảnh hưởng các dự án khác, và `settings.json` của demo chặn sẵn các lệnh làm thay đổi hạ tầng
(`terraform apply`, `kubectl apply`, `helm upgrade`...). Khi đã quen, bạn có thể cài toàn máy như
[README gốc](../../../README.md#cài-đặt).

## 3. Cài công cụ kiểm tra

Agent dùng các công cụ này để tự kiểm tra code nó viết (mức quyền L1). Trong WSL / Ubuntu:

```bash
# Terraform (bản chính thức của HashiCorp)
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
  | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install -y terraform

# kustomize, kubeconform, promtool, amtool: tải bản phát hành từ GitHub của từng dự án
#   https://github.com/kubernetes-sigs/kustomize/releases
#   https://github.com/yannh/kubeconform/releases
#   https://github.com/prometheus/prometheus/releases      (promtool nằm trong gói prometheus)
#   https://github.com/prometheus/alertmanager/releases    (amtool nằm trong gói alertmanager)
# giải nén và chép file chạy vào ~/.local/bin

# Hoặc, nếu đã có Go:
go install sigs.k8s.io/kustomize/kustomize/v5@latest
go install github.com/yannh/kubeconform/cmd/kubeconform@latest
go install github.com/prometheus/prometheus/cmd/promtool@latest
go install github.com/prometheus/alertmanager/cmd/amtool@latest
```

Kiểm tra:

```bash
bash scripts/check-all.sh
```

Chỉ cần Terraform là đã chạy được phần quan trọng nhất (plan). Công cụ chưa cài sẽ được báo `BỎ QUA`.

## 4. Gọi agent đầu tiên

```bash
cd ~/code/IaC-agent/examples/demo-shop
claude
```

Trong Claude Code, gõ `/agents` để thấy 15 agent, và gõ `/iac` để thấy các workflow (`/iac-infra-change`, `/iac-multi-review`...). Sau đó gõ:

```text
Dùng agent platform-lead. Môi trường: dev.
Tôi có một ứng dụng demo-shop (API Python trong app/, dùng PostgreSQL) và chưa có hạ tầng gì.
Tôi muốn chạy nó trên AWS, region ap-southeast-1, bằng EKS và GitOps.
Hãy cho tôi biết cần làm những bước nào, theo thứ tự, và agent hay workflow nào phụ trách mỗi bước.
```

### Agent trả về (mẫu, rút gọn)

```text
status: DONE

Phân loại: dự án mới, có thay đổi topology (VPC, cluster, database mới) → cần thiết kế trước.

Kế hoạch đề xuất:
| # | Việc                                   | Ai làm                              | Đầu ra                          |
| 1 | Thiết kế nền tảng, ADR                 | cloud-architect                      | ADR-001, tiêu chí nghiệm thu    |
| 2 | VPC, EKS, RDS, ECR bằng Terraform      | workflow infra-change (iac-engineer) | infra/terraform, plan           |
| 3 | Đưa demo-shop lên EKS qua Argo CD      | workflow new-service-onboarding      | gitops/, Argo CD Application    |
| 4 | Prometheus + Grafana, SLO              | workflow observability-setup, slo-definition | rule, dashboard, runbook |
| 5 | Diễn tập sự cố                         | workflow incident-response, postmortem | nhật ký, postmortem           |

Thiếu thông tin (NEEDS_CONTEXT cho bước 2):
- Không thấy credential AWS. Plan sẽ chạy ở chế độ offline (credential giả); kết quả không
  phản ánh hạ tầng thật. Khi có tài khoản, cấp một role CHỈ ĐỌC qua AWS SSO.
- Ai là owner của service? (dùng cho tag Owner và người nhận cảnh báo)

Trade-off (ABC): bắt đầu bằng dev với 1 NAT Gateway và RDS single-AZ để rẻ; phương án không chọn là
dựng giống prod ngay (3 NAT, Multi-AZ) vì tốn gấp khoảng 2 lần khi chưa có người dùng.

commands_for_human: (chưa có)
```

### Vì sao agent trả lời như vậy

- **platform-lead không viết code.** Nó là điểm vào: phân loại yêu cầu, chọn agent/workflow, gom kết quả. Khi chưa biết gọi ai, cứ bắt đầu bằng nó.
- **"Đổi topology" kích hoạt bước thiết kế.** VPC, cluster, database mới là những thứ khó đảo ngược, nên workflow `infra-change` bắt buộc có ADR trước khi viết code.
- **Mọi agent trả về cùng một khung** (`status`, `blast_radius`, `rollback_plan`, `cost_delta`, `commands_for_human`), định nghĩa trong [`skills/iac-preamble/SKILL.md`](../../../skills/iac-preamble/SKILL.md). Học đọc khung này một lần là đọc được mọi agent.
- **`NEEDS_CONTEXT` không phải lỗi.** Agent dừng để hỏi thay vì đoán (Iron Law 5: không đoán trạng thái hạ tầng).

## 5. Tùy chọn: làm demo bằng GitHub Copilot

Mọi bước của demo làm được bằng GitHub Copilot thay cho Claude Code. Prompt giữ nguyên, chỉ khác cách cài và gọi.

```bash
cd ~/code/IaC-agent/examples/demo-shop
bash scripts/setup-copilot.sh      # cài vào examples/demo-shop/.github/ (không commit, không đụng .claude/)
code .                             # mở RIÊNG thư mục demo-shop trong VS Code
```

Trong VS Code: chọn *Trust* thư mục, mở Copilot Chat ở chế độ **Agent**, chọn agent `platform-lead` trong ô chọn
agent rồi dán prompt ở mục 4. Workflow gọi bằng `/iac-infra-change ...` như bản Claude Code.

> **Copilot CLI và cloud agent** đọc `.github/` ở **gốc git repo**, mà demo-shop nằm trong repo IaC-agent. Muốn dùng
> hai cách này, chép demo-shop ra một repo riêng (`cp -r examples/demo-shop ~/code/demo-shop && cd ~/code/demo-shop && git init`),
> rồi chạy `bash ~/code/IaC-agent/scripts/install-copilot.sh .` trong đó.

Hook `iac-guard` chặn `terraform apply`, `kubectl apply`, `helm upgrade`… giống `.claude/settings.json`, nhưng Copilot
không có danh sách lệnh được tự cho phép: nó sẽ hỏi bạn trước khi chạy `terraform plan`. Chi tiết và giới hạn:
[docs/copilot.md](../../../docs/copilot.md).

Tiếp theo: [Bước 2: Hạ tầng AWS bằng Terraform](02-infra-change-terraform.md).
