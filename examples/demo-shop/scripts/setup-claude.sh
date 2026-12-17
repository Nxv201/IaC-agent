#!/usr/bin/env bash
# Cài bộ agent iac-agent vào .claude/ của thư mục demo (cài theo dự án, không đụng ~/.claude).
#
#   cd examples/demo-shop && bash scripts/setup-claude.sh
set -euo pipefail

cd "$(dirname "$0")/.."
REPO_ROOT="$(cd ../.. && pwd)"

mkdir -p .claude/agents .claude/skills
cp -r "$REPO_ROOT"/agents/. .claude/agents/
cp -r "$REPO_ROOT"/skills/. .claude/skills/

# Lớp bảo vệ: chặn apply/destroy/kubectl apply..., cho phép plan/validate/diff.
if [ ! -f .claude/settings.json ]; then
  cp "$REPO_ROOT"/templates/settings.json .claude/settings.json
  echo "Đã tạo .claude/settings.json từ templates/settings.json"
else
  echo "Đã có .claude/settings.json: hãy tự gộp phần permissions từ templates/settings.json"
fi

echo "Agent:    $(ls .claude/agents/*.md | wc -l) file"
echo "Workflow: $(grep -l '^type: workflow' .claude/skills/*/SKILL.md | wc -l) skill (/iac-...)"
echo "Skill:    $(ls -d .claude/skills/*/ | wc -l) thư mục (gồm workflow, luật chung và kiến thức)"
echo "Xong. Chạy 'claude' trong thư mục examples/demo-shop."
