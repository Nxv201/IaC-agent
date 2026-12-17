#!/usr/bin/env bash
# Kiểm tra hook iac-guard của bản Copilot: lệnh làm thay đổi hạ tầng bị chặn, lệnh plan / đọc được phép.
#
#   bash scripts/test-copilot-hook.sh
#
# Nếu có pwsh trong PATH, chạy cùng bộ ca kiểm tra cho iac-guard.ps1.
set -uo pipefail

HOOKS="$(cd "$(dirname "$0")/.." && pwd)/copilot/.github/hooks"
fail=0

cmd() { # toolName command -> Copilot-format JSON payload
  local cmd="${2//\\/\\\\}"; cmd="${cmd//\"/\\\\\\\"}"
  printf '{"toolName":"%s","toolArgs":"{\\"command\\":\\"%s\\"}"}' "$1" "$cmd"
}

DENY=(
  "bash|terraform apply -auto-approve"
  "bash|cd infra && terraform -chdir=live/dev apply dev.tfplan"
  "bash|/usr/local/bin/terraform destroy"
  "powershell|terraform.exe apply"
  "bash|kubectl -n prod delete pod web-1"
  "bash|kubectl --context prod apply -f x.yaml"
  "bash|helm upgrade --install web ./chart"
  "bash|aws --profile dev cloudformation deploy --template-file t.yml"
  "bash|aws s3 rm s3://bucket --recursive"
  "bash|argocd app sync demo-shop"
  "bash|echo start; ansible-playbook site.yml"
)
ALLOW=(
  "bash|terraform plan -out dev.tfplan"
  "bash|terraform show -json dev.tfplan"
  "bash|kubectl get pods -n prod"
  "bash|kubectl diff -k overlays/dev"
  "bash|helm diff upgrade web ./chart"
  "bash|terraform-docs markdown ."
  "edit|write README: run terraform apply dev.tfplan"
)

run_case() { # runner expect tool|command
  local runner="$1" expect="$2" tool="${3%%|*}" command="${3#*|}" out
  out="$(cmd "$tool" "$command" | $runner)"
  if [ "$expect" = deny ] && [[ "$out" != *'"deny"'* ]]; then
    echo "FAIL ($runner): should deny: $command"; fail=1
  elif [ "$expect" = allow ] && [ "$out" != "{}" ]; then
    echo "FAIL ($runner): should allow: $command -> $out"; fail=1
  fi
}

runners=("bash $HOOKS/iac-guard.sh")
command -v pwsh >/dev/null 2>&1 && runners+=("pwsh -NoProfile -File $HOOKS/iac-guard.ps1")

for r in "${runners[@]}"; do
  for c in "${DENY[@]}"; do run_case "$r" deny "$c"; done
  for c in "${ALLOW[@]}"; do run_case "$r" allow "$c"; done
  # VS Code compatible payload (snake_case)
  out="$(printf '{"tool_name":"run_in_terminal","tool_input":{"command":"terraform apply"}}' | $r)"
  [[ "$out" == *'"deny"'* ]] || { echo "FAIL ($r): snake_case payload not denied"; fail=1; }
done

[ "$fail" -eq 0 ] && echo "iac-guard: ${#DENY[@]} deny + ${#ALLOW[@]} allow cases passed (${#runners[@]} runner)."
exit "$fail"
