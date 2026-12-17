#!/usr/bin/env bash
# Kiểm tra toàn bộ demo mà KHÔNG cần tài khoản AWS hay cluster Kubernetes.
# Mỗi công cụ thiếu sẽ được bỏ qua kèm thông báo, không làm hỏng các bước khác.
#
#   bash scripts/check-all.sh
set -uo pipefail

cd "$(dirname "$0")/.."
DEMO_DIR="$(pwd)"
failed=0
CRD_SCHEMAS='https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'

step() { printf '\n== %s ==\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1 || { echo "BỎ QUA: chưa cài $1"; return 1; }; }
run() { "$@" || { echo "LỖI: $*"; failed=1; }; }

step "1. Terraform: fmt, validate, plan (offline)"
if have terraform; then
  cd infra/terraform/live/dev
  run terraform fmt -check -recursive ../..
  run terraform init -input=false -no-color >/dev/null
  run terraform validate -no-color
  run terraform plan -input=false -no-color -out=dev.tfplan
  if have jq; then
    terraform show -json dev.tfplan |
      jq -r '.resource_changes[] | select(.change.actions != ["no-op"] and .change.actions != ["read"]) | "\(.change.actions | join(",")) \(.address)"' |
      sort | awk '{print "  " $0}'
  fi
  cd "$DEMO_DIR"
fi

step "2. Kubernetes: kustomize build + kubeconform"
if have kustomize && have kubeconform; then
  for dir in gitops/apps/demo-shop/overlays/dev gitops/platform/monitoring gitops/platform/external-secrets; do
    echo "-- $dir"
    kustomize build "$dir" >/tmp/demo-shop-render.yaml || { echo "LỖI: kustomize build $dir"; failed=1; continue; }
    run kubeconform -strict -summary -schema-location default -schema-location "$CRD_SCHEMAS" /tmp/demo-shop-render.yaml
  done
  echo "-- gitops/argocd"
  run kubeconform -strict -summary -schema-location default -schema-location "$CRD_SCHEMAS" gitops/argocd/
fi

step "3. Prometheus rules: promtool check + unit test"
if have python3 && have promtool; then
  run python3 scripts/extract-monitoring-config.py
  run promtool check rules observability/tests/.generated/demo-shop-slo.rules.yaml
  (cd observability/tests && promtool test rules demo-shop-slo.test.yaml) || { echo "LỖI: promtool test rules"; failed=1; }
fi

step "4. Alertmanager: amtool check-config + route test"
if have amtool && [ -f observability/tests/.generated/alertmanager.yaml ]; then
  am=observability/tests/.generated/alertmanager.yaml
  run amtool check-config "$am"
  run amtool config routes test --config.file="$am" --verify.receivers=shop-page severity=page alertname=DemoShopAvailabilityBudgetBurnFast
  run amtool config routes test --config.file="$am" --verify.receivers=shop-ticket severity=ticket alertname=DemoShopAvailabilityBudgetBurnSlow
  run amtool config routes test --config.file="$am" --verify.receivers=null alertname=Watchdog
fi

echo
if [ "$failed" -eq 0 ]; then echo "TẤT CẢ KIỂM TRA ĐỀU QUA (các bước BỎ QUA không tính)."; else echo "CÓ KIỂM TRA LỖI, xem log ở trên."; fi
exit "$failed"
