#!/usr/bin/env python3
"""Tách rule Prometheus và cấu hình Alertmanager ra file thuần để promtool / amtool kiểm tra.

Nguồn sự thật nằm trong gitops/ (PrometheusRule và values Helm). Script này chỉ sinh file tạm
vào observability/tests/.generated/ (đã gitignore).
"""

import pathlib
import sys

import yaml

root = pathlib.Path(__file__).resolve().parent.parent
out = root / "observability" / "tests" / ".generated"
out.mkdir(parents=True, exist_ok=True)

rule = yaml.safe_load((root / "gitops/apps/demo-shop/base/prometheusrule-slo.yaml").read_text(encoding="utf-8"))
(out / "demo-shop-slo.rules.yaml").write_text(
    yaml.safe_dump({"groups": rule["spec"]["groups"]}, allow_unicode=True, sort_keys=False), encoding="utf-8"
)

values = yaml.safe_load(
    (root / "gitops/platform/monitoring/values-kube-prometheus-stack.yaml").read_text(encoding="utf-8")
)
(out / "alertmanager.yaml").write_text(
    yaml.safe_dump(values["alertmanager"]["config"], allow_unicode=True, sort_keys=False), encoding="utf-8"
)
print(f"wrote {out}", file=sys.stderr)
