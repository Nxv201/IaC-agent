# Dùng iac-agent với GitHub Copilot

Bộ agent này viết cho Claude Code, nhưng giờ có thêm **bản cho GitHub Copilot** trong thư mục
[`copilot/`](../copilot/). Bản Copilot được **sinh tự động** từ cùng một nguồn (`agents/`, `skills/`,
`templates/settings.json`), nên cách dùng với Claude Code không thay đổi gì.

Copilot dùng được bản này ở ba nơi:

| Nơi dùng | Là gì | Đọc gì từ dự án |
|----------|-------|-----------------|
| **VS Code (Copilot Chat, chế độ Agent)** | Trợ lý trong editor, sửa file và chạy lệnh terminal | `.github/agents`, `.github/skills`, `.github/instructions`, `.github/hooks` |
| **Copilot CLI** (lệnh `copilot`) | Trợ lý trong terminal, giống Claude Code | như trên |
| **Copilot cloud agent** (trước gọi là coding agent) | Bạn giao issue cho Copilot trên GitHub.com, nó tự làm trên máy ảo của GitHub và mở PR | như trên, đọc từ nhánh mặc định của repo |

## 1. Claude Code và Copilot khác nhau ở đâu

| Thành phần | Claude Code | GitHub Copilot | Ghi chú |
|------------|-------------|----------------|---------|
| Agent chuyên môn | `agents/<tên>.md` → `.claude/agents/` | `.github/agents/<tên>.agent.md` | Copilot gọi là *custom agent* |
| Công cụ của agent | `tools: Read, Grep, Glob, Bash, Edit, Write` | `tools: ['read', 'search', 'execute', 'edit']` | Script tự đổi tên. Copilot không tách `Edit` và `Write` |
| Luật chung (L0-L4, Iron Laws) | Skill `iac-preamble` được **nạp sẵn** qua `skills:` | Agent được dặn **tự đọc** `.github/skills/iac-preamble/SKILL.md`, cộng file instructions luôn được nạp | Copilot không có cơ chế nạp sẵn skill cho custom agent trên mọi nơi |
| Workflow và kiến thức | `skills/<tên>/SKILL.md` → `.claude/skills/` | `.github/skills/<tên>/SKILL.md` | Cùng chuẩn *Agent Skills*, gọi bằng `/iac-infra-change`… |
| Điều phối nhiều agent | Phiên chính dùng **Agent tool** gọi subagent | Phiên chính dùng công cụ `agent` của Copilot để chạy custom agent như subagent | Trong agent của chúng ta, không agent nào được gọi agent khác (giữ như bản Claude) |
| Chặn lệnh nguy hiểm | `templates/settings.json` (`permissions.deny`) | Hook `preToolUse` **iac-guard** (`.github/hooks/iac-guard.json`) | Danh sách chặn sinh từ chính `settings.json` |
| Luật luôn áp dụng | (agent tự mang) | `.github/instructions/iac-agent.instructions.md` (`applyTo: "**"`) | Không đè `copilot-instructions.md` sẵn có của bạn |

## 2. Một nguồn sự thật: sửa ở đâu?

```text
agents/*.md, skills/*/SKILL.md, templates/settings.json      ← chỉ sửa ở đây
        │
        └── python3 scripts/build-copilot.py                  ← sinh lại
                │
                └── copilot/.github/                          ← KHÔNG sửa tay (mỗi file có dòng GENERATED)
```

- Sửa agent hay skill như bình thường, rồi chạy `python3 scripts/build-copilot.py` và commit cả thư mục `copilot/`.
- `python3 scripts/build-copilot.py --check` báo lỗi nếu `copilot/` lệch với nguồn. GitHub Actions
  ([`copilot-sync`](../.github/workflows/copilot-sync.yml)) chạy kiểm tra này và bộ test hook trên mọi PR,
  nên quên sinh lại sẽ bị phát hiện ngay.
- Script chỉ dùng thư viện chuẩn của Python 3.8+, không cần cài gì thêm. Người **dùng** bộ agent không cần
  Python: bản sinh sẵn đã nằm trong repo.

Script làm những việc sau với mỗi file:

1. Giữ trong frontmatter những trường Copilot hiểu (`name`, `description`, `tools` đã đổi tên; với skill thêm
   `argument-hint`, `user-invocable`…). Các trường riêng của bộ này (`permission_level`, `skills`,
   `collaborates_with`, `completion_marker`…) được chuyển xuống thân bài thành khối YAML để model vẫn đọc được.
2. Đổi đường dẫn: `.claude/skills/` → `.github/skills/`, `~/.claude/skills/` → `~/.copilot/skills/`,
   `${CLAUDE_SKILL_DIR}/../` → `.github/skills/`, `templates/settings.json` → `.github/hooks/iac-guard.json`.
3. Thêm một đoạn ngắn "GitHub Copilot edition" giải thích các từ của Claude Code (Agent tool, subagent, phiên
   chính) tương ứng với gì trong Copilot. Nội dung prompt giữ nguyên tiếng Anh như bản gốc.
4. Báo lỗi nếu agent dùng công cụ chưa có cách đổi tên, hoặc prompt vượt giới hạn 30.000 ký tự của Copilot.

## 3. Cài vào dự án của bạn

Copilot đọc cấu hình từ thư mục `.github/` **ở gốc repo** của dự án hạ tầng (không phải repo IaC-agent này).

```bash
# Linux, macOS, WSL, Git Bash
git clone https://github.com/Nxv201/IaC-agent.git
bash IaC-agent/scripts/install-copilot.sh ~/code/du-an-ha-tang
```

```powershell
# Windows PowerShell
git clone https://github.com/Nxv201/IaC-agent.git
powershell -ExecutionPolicy Bypass -File IaC-agent\scripts\install-copilot.ps1 C:\code\du-an-ha-tang
```

Script chép 4 thư mục `agents`, `skills`, `hooks`, `instructions` vào `.github/` của dự án. Nó chỉ ghi đè file
cùng tên của iac-agent, không xóa file khác, không đụng `.claude/`, `CLAUDE.md` hay `copilot-instructions.md`.
Commit các file này để cả nhóm (và Copilot cloud agent) cùng dùng.

**Cài toàn máy (tùy chọn).** Copilot cũng đọc agent ở `~/.copilot/agents/` và skill ở `~/.copilot/skills/`.
Bạn có thể chép `copilot/.github/agents/*` và `copilot/.github/skills/*` vào đó. Hook và instructions vẫn nên cài
theo dự án, vì lệnh trong hook trỏ tới `.github/hooks/` của dự án.

## 4. Gọi agent và workflow

### VS Code

1. Cài extension GitHub Copilot Chat, mở **đúng thư mục gốc dự án** (File › Open Folder), chọn *Trust* khi được hỏi
   (hook chỉ chạy trong thư mục được tin cậy).
2. Mở Copilot Chat, chọn chế độ **Agent**.
3. Gọi một agent: chọn `iac-engineer`, `platform-lead`… trong ô chọn agent, rồi gõ yêu cầu.
4. Gọi workflow: gõ `/iac-infra-change dev: thêm SQS queue cho đơn hàng`, hoặc chỉ mô tả việc bằng lời.
   Phiên chính sẽ đọc skill `iac-orchestration` rồi giao từng bước cho custom agent như subagent.

### Copilot CLI

```bash
cd ~/code/du-an-ha-tang
copilot
```

Trong phiên CLI, chọn agent bằng `/agent`, gõ `/iac-infra-change ...` để chạy workflow, hoặc mô tả việc bằng lời
để Copilot tự giao cho agent phù hợp. Trên Windows, CLI dùng bản hook PowerShell (`iac-guard.ps1`).

### Copilot cloud agent (trên GitHub.com)

1. Commit `.github/` đã cài vào nhánh mặc định.
2. Tạo issue, giao cho Copilot và chọn custom agent (ví dụ `iac-engineer`). Copilot làm trên máy ảo Linux của GitHub
   và mở pull request: nó **không** tự merge, nên vẫn có người duyệt.
3. Máy ảo mặc định không có Terraform hay credential AWS. Nếu muốn agent chạy `terraform plan` ở đó, thêm workflow
   `copilot-setup-steps.yml` để cài công cụ và lấy credential **chỉ đọc** qua OIDC. Nếu không, agent chỉ sinh code
   và ghi lệnh plan vào `commands_for_human`.

## 5. Lớp bảo vệ: Copilot chặn được gì, không chặn được gì

Hook **iac-guard** chạy trước mỗi lần Copilot gọi công cụ. Nếu công cụ là terminal / shell và lệnh bắt đầu bằng
một mục trong [`iac-guard-deny.txt`](../copilot/.github/hooks/iac-guard-deny.txt) (sinh từ `templates/settings.json`:
`terraform apply/destroy`, `kubectl apply/delete`, `helm upgrade`, `aws cloudformation deploy`, `argocd app sync`…),
hook trả về `deny` kèm lý do, và Copilot không chạy lệnh đó. Hook bắt được cả dạng có cờ ở giữa như
`terraform -chdir=live/dev apply` hay `kubectl -n prod delete`, và cả đường dẫn đầy đủ hay `terraform.exe`.
Sửa file có chứa chữ "terraform apply" (ví dụ ghi vào `commands_for_human`) vẫn được phép.

Kiểm tra hook bằng `bash scripts/test-copilot-hook.sh` (chạy cả bản PowerShell nếu có `pwsh`).

| | Claude Code (`settings.json`) | Copilot (hook iac-guard) |
|---|---|---|
| Chặn lệnh apply / delete phổ biến | Có | Có, cùng danh sách |
| Chặn lệnh có cờ chen giữa (`terraform -chdir=x apply`) | Không | Có |
| Danh sách **cho phép** (plan, validate, diff chạy không cần hỏi) | Có (`allow`) | **Không**: hook chỉ chặn. Copilot vẫn hỏi bạn trước khi chạy lệnh terminal, trừ khi bạn tự bật tự duyệt |
| Người dùng tự tắt được | Sửa `settings.json` | Tắt `chat.useHooks` trong VS Code, hoặc không tin cậy thư mục: hook không chạy |
| Cloud agent | Không áp dụng | Chạy hook bản bash; quyết định "ask" bị coi là "deny" |
| Lệnh `aws ... delete-*`, script tự viết, lệnh gọi gián tiếp (`bash deploy.sh`) | Không chặn hết | Không chặn hết |

Vì vậy, giống bản Claude Code: **lớp bảo vệ chính là credential AWS chỉ đọc** (và kube context chỉ đọc) cho phiên
chạy agent. Hook và luật L1 trong prompt chỉ là lưới an toàn.

## 6. Dùng song song Claude Code và Copilot

- Cài cả hai vào cùng một dự án được: Claude Code đọc `.claude/`, Copilot đọc `.github/`. Không file nào đè lên nhau.
- VS Code cũng đọc được agent và skill định dạng Claude trong `.claude/` (và `~/.claude/`). Nếu cài cả hai, bạn có
  thể thấy hai agent hoặc skill trùng tên trong VS Code. Hãy chọn bản từ `.github/`: tên công cụ và đường dẫn đã
  được đổi cho Copilot.
- Sửa agent luôn ở `agents/` và `skills/` của repo IaC-agent, rồi sinh lại và cài lại cho cả hai.

## Nguồn tham khảo

- [Custom agents configuration (GitHub Docs)](https://docs.github.com/en/copilot/reference/custom-agents-configuration)
- [Custom agent file reference (VS Code)](https://code.visualstudio.com/docs/agents/reference/custom-agent-file-reference)
- [Agent Skills reference (VS Code)](https://code.visualstudio.com/docs/agents/reference/agent-skills-reference)
- [Hooks reference (GitHub Docs)](https://docs.github.com/en/copilot/reference/hooks-reference)
- [Configure agent hooks in VS Code](https://code.visualstudio.com/docs/agent-customization/hooks)
- [Copilot CLI hooks tutorial](https://docs.github.com/en/copilot/tutorials/copilot-cli-hooks)
- [About custom agents in Copilot CLI](https://docs.github.com/en/copilot/concepts/agents/copilot-cli/about-custom-agents)
