#!/usr/bin/env bash
# Cài bộ iac-agent cho GitHub Copilot vào .github/ của thư mục demo (không đụng .claude/).
#
#   cd examples/demo-shop && bash scripts/setup-copilot.sh
#
# Sau đó mở RIÊNG thư mục examples/demo-shop trong VS Code (File > Open Folder) để Copilot đọc .github/ này.
# Với Copilot CLI hoặc cloud agent, chép demo-shop ra một repo riêng (xem steps/01-cai-dat-va-goi-agent.md).
set -euo pipefail

cd "$(dirname "$0")/.."
REPO_ROOT="$(cd ../.. && pwd)"
bash "$REPO_ROOT/scripts/install-copilot.sh" "$(pwd)"
