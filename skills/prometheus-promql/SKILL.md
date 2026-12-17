---
name: prometheus-promql
description: "Prometheus on Kubernetes/AWS: kube-prometheus-stack, ServiceMonitor/PodMonitor, Amazon Managed Service for Prometheus, metric types and naming, label cardinality, PromQL patterns (rate, histogram_quantile, aggregation, absent), recording rules, promtool checks and rule unit tests. For writing queries and rules as code."
version: 0.1.0
category: sre
triggers: ["prometheus", "promql", "recording rule", "servicemonitor", "podmonitor", "kube-prometheus-stack", "amp", "managed prometheus", "promtool", "cardinality", "exporter", "histogram"]
used_by: [sre-engineer, k8s-platform-engineer, incident-commander, mlops-engineer, cloud-ops-engineer]
related_skills: [alertmanager-alerting, grafana-dashboards, slo-engineering, observability, eks-gitops]
anti_patterns:
  - "rate() over a gauge, or a raw counter value on a graph"
  - "Averaging percentiles (avg of p99) instead of aggregating histogram buckets"
  - "User IDs, request IDs, full URLs or emails as label values"
  - "rate() windows shorter than 4x the scrape interval"
  - "Copy-pasting the same long query into many alerts and panels instead of a recording rule"
  - "Editing rules in the running Prometheus instead of in Git"
---

# Prometheus and PromQL

## Where Prometheus runs (AWS options)

| Option | When | Notes |
|--------|------|-------|
| kube-prometheus-stack (Helm) in EKS | Default for EKS; full control | Prometheus Operator, Alertmanager, Grafana, node-exporter, kube-state-metrics. Delivered via GitOps |
| Amazon Managed Service for Prometheus (AMP) | Long retention, many clusters, less ops | Ingest with an in-cluster agent (Prometheus in agent mode, ADOT, or AWS managed collector). Rules and Alertmanager config are uploaded via API/IaC; Alertmanager receivers are limited to SNS |
| Prometheus on EC2 | Non-Kubernetes fleets | EC2 service discovery; node_exporter on each host |

Pin the Helm chart version. Set retention and storage explicitly (`retention`, `retentionSize`, PVC size). For more than one cluster, add an `cluster` external label.

## Scraping on Kubernetes

```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: checkout
  namespace: checkout
  labels: { release: kube-prometheus-stack }   # must match the Prometheus serviceMonitorSelector
spec:
  selector: { matchLabels: { app.kubernetes.io/name: checkout } }
  endpoints:
    - port: http-metrics
      interval: 30s
      path: /metrics
```

Check targets: `up{job="checkout"}` must be 1. A missing target is the most common reason for "no data".

## Metric types

| Type | Use | Query with |
|------|-----|------------|
| Counter (`_total`) | Requests, errors, bytes | `rate()` / `increase()`; never the raw value |
| Gauge | Queue depth, memory, temperature | Raw value, `avg_over_time`, `max_over_time`, `predict_linear` |
| Histogram (`_bucket`, `_sum`, `_count`) | Latency, sizes | `histogram_quantile()` over `rate(..._bucket)` |
| Summary | Client-side quantiles | Cannot be aggregated across instances; prefer histograms |

Naming: `<namespace>_<what>_<unit>_<suffix>`, base units (seconds, bytes), e.g. `http_server_request_duration_seconds_bucket`.

## Cardinality

Series count = product of label value counts. Keep labels bounded: `method`, `status_code` class, `route` template (`/orders/{id}`, not `/orders/123`). Find offenders:

```promql
topk(10, count by (__name__) ({__name__=~".+"}))
count by (route) (http_server_request_duration_seconds_count)
```

## PromQL patterns

```promql
# Request rate per service
sum by (service) (rate(http_requests_total[5m]))

# Error ratio (5xx / all)
sum by (service) (rate(http_requests_total{code=~"5.."}[5m]))
/
sum by (service) (rate(http_requests_total[5m]))

# p99 latency: aggregate buckets first, keep le
histogram_quantile(0.99, sum by (service, le) (rate(http_server_request_duration_seconds_bucket[5m])))

# Share of requests faster than 300 ms (latency SLI; needs a 0.3 bucket)
sum(rate(http_server_request_duration_seconds_bucket{le="0.3"}[5m]))
/
sum(rate(http_server_request_duration_seconds_count[5m]))

# Disk full in 4 hours
predict_linear(node_filesystem_avail_bytes{fstype!~"tmpfs|overlay"}[6h], 4*3600) < 0

# Target disappeared
absent(up{job="checkout"} == 1)

# Pod restarts in the last hour
increase(kube_pod_container_status_restarts_total[1h]) > 3
```

Rules of thumb: `rate` then `sum` (never `sum` then `rate`); range window ≥ 4× scrape interval; use `by (...)` to keep only labels you need; `offset 1w` for week-over-week comparison.

## Recording rules

Name as `level:metric:operations`. Precompute what dashboards and alerts reuse.

```yaml
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: checkout-recording
  namespace: checkout
  labels: { release: kube-prometheus-stack }
spec:
  groups:
    - name: checkout.recording
      interval: 30s
      rules:
        - record: service:http_requests:rate5m
          expr: sum by (service) (rate(http_requests_total[5m]))
        - record: service:http_errors:ratio_rate5m
          expr: |
            sum by (service) (rate(http_requests_total{code=~"5.."}[5m]))
            / sum by (service) (rate(http_requests_total[5m]))
```

## Checks the agent runs (L1, no side effects)

```bash
promtool check rules rules/*.yaml              # plain rule files (extract spec from PrometheusRule first)
promtool test rules tests/*.test.yaml          # unit tests for alerts and recording rules
promtool check config prometheus.yml
# Query a read-only endpoint, if one is reachable:
promtool query instant http://prometheus:9090 'up{job="checkout"}'
```

Rule unit test skeleton:

```yaml
rule_files: [../rules/checkout.yaml]
evaluation_interval: 1m
tests:
  - interval: 1m
    input_series:
      - series: 'http_requests_total{service="checkout",code="500"}'
        values: '0+10x60'
      - series: 'http_requests_total{service="checkout",code="200"}'
        values: '0+90x60'
    alert_rule_test:
      - eval_time: 60m
        alertname: CheckoutHighErrorRate
        exp_alerts:
          - exp_labels: { severity: page, service: checkout }
```

Changes to Prometheus config, rules or Helm values go through Git (GitOps); applying them is for humans.

## Review checklist

- [ ] Every new metric has bounded labels; no IDs in labels
- [ ] Counters queried with `rate`/`increase`; histograms aggregated `by (le)`
- [ ] Reused expressions are recording rules with `level:metric:operations` names
- [ ] `promtool check rules` and `promtool test rules` pass
- [ ] Retention and storage size set; chart version pinned
