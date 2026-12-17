# Bản GitHub Copilot của iac-agent

Thư mục `.github/` ở đây được **sinh tự động** bởi [`scripts/build-copilot.py`](../scripts/build-copilot.py) từ
`agents/`, `skills/` và `templates/settings.json`. Đừng sửa tay: sửa nguồn rồi chạy

```bash
python3 scripts/build-copilot.py          # sinh lại
python3 scripts/build-copilot.py --check  # kiểm tra đồng bộ (CI cũng chạy)
```

| Đường dẫn | Nội dung |
|-----------|----------|
| `.github/agents/*.agent.md` | 15 custom agent |
| `.github/skills/*/SKILL.md` | Luật chung `iac-preamble`, điều phối, 12 workflow `/iac-...`, skill kiến thức |
| `.github/instructions/iac-agent.instructions.md` | Luật L1 luôn được nạp (`applyTo: "**"`) |
| `.github/hooks/` | Hook `iac-guard` chặn apply / delete (bash + PowerShell) |

Cài vào dự án: `bash scripts/install-copilot.sh <thư-mục-dự-án>` (Windows: `scripts\install-copilot.ps1`).
Hướng dẫn đầy đủ bằng tiếng Việt: [docs/copilot.md](../docs/copilot.md).
