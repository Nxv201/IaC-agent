#!/usr/bin/env bash
# Cài bộ iac-agent cho GitHub Copilot vào một dự án (repo) của bạn.
#
#   bash scripts/install-copilot.sh /đường/dẫn/tới/du-an
#
# Chép copilot/.github/{agents,skills,hooks,instructions} vào <du-an>/.github/. Chỉ ghi đè các file của
# iac-agent (cùng tên), không xóa file khác trong .github/ của bạn, không đụng .claude/ hay CLAUDE.md.
# Không cần Python: bản Copilot đã được sinh sẵn trong copilot/ (xem scripts/build-copilot.py).
set -euo pipefail

if [ $# -ne 1 ]; then
  echo "Cách dùng: bash scripts/install-copilot.sh <thư-mục-dự-án>" >&2
  exit 2
fi

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$REPO_ROOT/copilot/.github"
TARGET="$(cd "$1" && pwd)"

if [ ! -d "$SRC/agents" ]; then
  echo "Không thấy $SRC/agents. Chạy: python3 scripts/build-copilot.py" >&2
  exit 1
fi
if [ "$TARGET" = "$REPO_ROOT" ]; then
  echo "Hãy cài vào dự án hạ tầng của bạn, không phải vào chính repo IaC-agent." >&2
  exit 1
fi

for sub in agents skills hooks instructions; do
  mkdir -p "$TARGET/.github/$sub"
  cp -R "$SRC/$sub/." "$TARGET/.github/$sub/"
done
chmod +x "$TARGET/.github/hooks/iac-guard.sh"

if ! git -C "$TARGET" rev-parse --show-toplevel >/dev/null 2>&1; then
  echo "Lưu ý: $TARGET chưa phải git repo. Copilot CLI và Copilot cloud agent đọc .github/ ở gốc repo."
elif [ "$(git -C "$TARGET" rev-parse --show-toplevel)" != "$TARGET" ]; then
  echo "Lưu ý: $TARGET không phải gốc git repo. Copilot CLI và cloud agent đọc .github/ ở gốc repo;"
  echo "       VS Code vẫn đọc được nếu bạn mở đúng thư mục này làm workspace."
fi

echo "Agent:       $(ls "$TARGET"/.github/agents/*.agent.md | wc -l | tr -d ' ') file trong .github/agents/"
echo "Skill:       $(ls -d "$SRC"/skills/*/ | wc -l | tr -d ' ') thư mục trong .github/skills/ (gồm workflow /iac-...)"
echo "Hook:        .github/hooks/iac-guard.json (chặn apply/destroy/delete...)"
echo "Instruction: .github/instructions/iac-agent.instructions.md"
echo "Xong. Mở dự án trong VS Code (Copilot Chat, chế độ Agent) hoặc chạy 'copilot' trong thư mục dự án."
