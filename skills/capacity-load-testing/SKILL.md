---
name: capacity-load-testing
description: "Capacity planning and load testing on AWS/EKS: saturation signals, headroom targets, forecasting with predict_linear, HPA and Karpenter limits, AWS service quotas, load test design with k6, interpreting results against SLOs. Load tests run only on non-prod and are launched by humans."
version: 0.1.0
category: sre
triggers: ["capacity", "capacity planning", "headroom", "load test", "stress test", "k6", "locust", "forecast", "service quota", "hpa", "scaling limit", "saturation"]
used_by: [sre-engineer, k8s-platform-engineer, cloud-architect, finops-analyst, mlops-engineer]
related_skills: [prometheus-promql, slo-engineering, eks-gitops, aws-cost-optimization]
anti_patterns:
  - "Sizing on average load instead of peak plus headroom"
  - "Load testing production or shared environments without an approved plan"
  - "Load tests that hit third-party APIs or real payment providers"
  - "HPA maxReplicas higher than node, IP or quota limits allow"
  - "Capacity reviews that ignore cost"
---

# Capacity Planning and Load Testing

## Saturation signals (what runs out first)

| Layer | Signal (PromQL or CloudWatch) |
|-------|-------------------------------|
| Pods | CPU usage / requests, memory working set / limits, throttling `container_cpu_cfs_throttled_periods_total` |
| Autoscaling | Current replicas vs `maxReplicas` (`kube_horizontalpodautoscaler_status_current_replicas`) |
| Nodes | Allocatable vs requested CPU/memory; Karpenter NodePool `limits` |
| Network | Free IPs per subnet (VPC CNI), NAT gateway connections, ALB target response time |
| Data | RDS CPU, connections vs `max_connections`, IOPS / throughput vs provisioned, storage free; DynamoDB throttled requests |
| Queues | Queue depth and age of oldest message |
| Account | AWS service quotas (vCPU per instance family, EIPs, ENIs, load balancers) |

## Headroom and forecast

- Target: serve peak traffic (and one AZ lost, for multi-AZ services) while staying under ~70% of the first saturating resource.
- Forecast with history, not guesses:

```promql
# Peak request rate per day over 30 days (trend input)
max_over_time(service:http_requests:rate5m{service="checkout"}[1d])

# Days until DB storage runs out (CloudWatch: FreeStorageSpace; Prometheus via exporter)
predict_linear(aws_rds_free_storage_space_average[7d], 30*86400) < 0
```

- Quotas (read-only):

```bash
aws service-quotas list-service-quotas --service-code ec2 --query "Quotas[?contains(QuotaName,'On-Demand')].[QuotaName,Value]"
aws ec2 describe-subnets --query "Subnets[].[SubnetId,AvailableIpAddressCount]"
```

## Capacity review output

| Resource | Current peak | Limit | Utilisation at peak | Forecast in 90 days | Action | Cost delta |
|----------|--------------|-------|---------------------|---------------------|--------|------------|

Actions become changes (HPA max, NodePool limits, instance class, quota increase request) through the infra-change workflow. finops-analyst prices each one.

## Load testing

1. **Goal:** a question, e.g. "does checkout hold p99 < 300 ms at 2× last Black Friday peak?"
2. **Environment:** staging sized like prod, or a dedicated perf environment. Never prod in the current mode.
3. **Traffic model:** real request mix from logs, realistic think time, ramp-up, steady state ≥ 15 minutes, spike test separately.
4. **Safety:** stub third-party APIs; use test accounts and data; tell owners of shared dependencies; set an abort condition.
5. **Observe:** the same SLO dashboard as prod, plus saturation signals above.

```javascript
// k6 script skeleton (checkout.js)
import http from 'k6/http';
import { check, sleep } from 'k6';
export const options = {
  stages: [
    { duration: '5m', target: 200 },   // ramp
    { duration: '20m', target: 200 },  // steady
    { duration: '5m', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.001'],           // matches 99.9% availability SLO
    http_req_duration: ['p(99)<300'],          // matches latency SLO
  },
};
export default function () {
  const res = http.get(`${__ENV.BASE_URL}/api/cart`);
  check(res, { 'status 200': (r) => r.status === 200 });
  sleep(1);
}
```

`k6 inspect checkout.js` validates the script (L1). Running the test generates real load, so the agent writes the run command (`k6 run -e BASE_URL=https://staging... checkout.js`) into `commands_for_human`.

## Reading results

- Find the knee: the load where latency rises sharply or errors start. Capacity = load just before the knee, minus headroom.
- Name the first saturated resource; that is what to scale or fix.
- Compare with autoscaling: did HPA and Karpenter react in time? How long did new nodes take?

## Checklist

- [ ] Saturation signals and quotas listed for each layer
- [ ] Headroom target and AZ-loss case covered
- [ ] Forecast from data with a date for each limit
- [ ] Load test plan names environment, traffic model, safety and abort conditions
- [ ] Every proposed action has a cost delta
