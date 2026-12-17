# Demo: demo-shop, học dùng bộ iac-agent qua một dự án thật

Demo này đi qua cả vòng đời hạ tầng của một ứng dụng nhỏ, **demo-shop** (API Python + PostgreSQL),
từ lúc chưa có gì tới lúc có sự cố và viết postmortem. Ở mỗi bước bạn sẽ thấy:

1. **Gõ gì** cho Claude Code (prompt gọi agent hoặc workflow).
2. **Agent trả về gì** (kết quả mẫu, rút gọn).
3. **Vì sao** agent làm như vậy.
4. **File được sinh ra**, đã commit sẵn trong thư mục này để bạn đọc kiến trúc ngay cả khi chưa chạy gì.

> Demo không tạo hạ tầng thật và không tốn tiền. Terraform chạy `plan` ở **chế độ offline**
> (credential giả), manifest Kubernetes được kiểm tra bằng `kustomize` + `kubeconform`,
> rule cảnh báo được kiểm tra bằng `promtool` và `amtool`. Xem [Giới hạn](#giới-hạn-của-chế-độ-offline).

## Kiến trúc được sinh ra

```mermaid
flowchart TB
  user([Người dùng]) -->|HTTPS| alb[ALB / ingress-nginx<br/>subnet public]

  subgraph aws[AWS ap-southeast-1 · VPC 10.20.0.0/16 · 3 AZ]
    subgraph pub[Subnet public x3]
      alb
      nat[NAT Gateway x1 ở dev]
    end
    subgraph app[Subnet app x3, private]
      subgraph eks[EKS demo-shop-dev · managed node group 2-4 x t3.medium]
        api[Deployment demo-shop<br/>2-6 pod, HPA, PDB, NetworkPolicy]
        eso[External Secrets Operator]
        prom[kube-prometheus-stack<br/>Prometheus · Alertmanager · Grafana]
        argo[Argo CD]
      end
    end
    subgraph db[Subnet db x3, không ra Internet]
      rds[(RDS PostgreSQL 17<br/>db.t4g.micro, mã hóa, backup 7 ngày)]
    end
    sm[Secrets Manager<br/>mật khẩu RDS do RDS tự quản lý]
    ecr[ECR demo-shop/api<br/>tag bất biến, quét khi push]
  end

  alb --> api
  api -->|5432, chỉ từ SG của EKS| rds
  eso -->|EKS Pod Identity, chỉ đọc| sm
  eso -->|tạo Secret demo-shop-db| api
  prom -->|cào /metrics 30s| api
  prom -->|page / ticket| slack([Slack #shop-oncall / #shop-alerts])
  argo -->|đồng bộ từ Git| api
  git[(GitHub repo<br/>gitops/)] --> argo
  app -.->|ra Internet| nat
```

Luồng thay đổi theo đúng mô hình của bộ agent: **agent sinh code và chạy plan → bạn review → bạn apply / merge**.

```text
Terraform (infra/)  → terraform plan (agent)  → terraform apply (bạn)   → AWS: VPC, EKS, RDS, ECR
Manifest (gitops/)  → kustomize + diff (agent) → merge PR (bạn)         → Argo CD đồng bộ vào cluster
```

## Các bước

Mỗi workflow gọi bằng `/iac-<tên>` (ví dụ `/iac-infra-change`) hoặc mô tả bằng lời; Claude Code điều phối các agent như subagent. Dùng GitHub Copilot cũng được, xem [bước 1, mục 5](steps/01-cai-dat-va-goi-agent.md#5-tùy-chọn-làm-demo-bằng-github-copilot).

| Bước | Bạn làm | Agent / workflow | File sinh ra |
|------|---------|------------------|--------------|
| [1. Cài đặt và gọi agent đầu tiên](steps/01-cai-dat-va-goi-agent.md) | Cài Claude Code trên Windows (WSL), cài agent vào demo | `platform-lead` | `.claude/` (không commit); dùng Copilot thì `.github/` qua `setup-copilot.sh` |
| [2. Hạ tầng AWS bằng Terraform](steps/02-infra-change-terraform.md) | Mô tả nhu cầu: VPC, EKS, RDS | workflow `infra-change` | [`infra/terraform/`](infra/terraform/), [ADR-001](architecture/adr-001-demo-shop-platform.md), [kết quả plan](sample-output/terraform-plan-dev-summary.txt) |
| [3. Đưa service lên Kubernetes bằng GitOps](steps/03-new-service-onboarding.md) | Mô tả service | workflow `new-service-onboarding` | [`gitops/apps/demo-shop/`](gitops/apps/demo-shop/), [`gitops/argocd/`](gitops/argocd/) |
| [4. Giám sát và SLO](steps/04-observability-slo.md) | Chọn Prometheus + Grafana, đặt mục tiêu SLO | workflow `observability-setup`, `slo-definition` | [`gitops/platform/monitoring/`](gitops/platform/monitoring/), [`observability/`](observability/) |
| [5. Sự cố và postmortem](steps/05-su-co-va-postmortem.md) | Giả lập: 5xx tăng sau khi deploy | workflow `incident-response`, `postmortem` | [`incidents/`](incidents/) |
| [6. Nhiều agent cùng đánh giá](steps/06-danh-gia-da-chieu.md) | Chọn cách gom kết nối DB với ngân sách và đội cụ thể | workflow `multi-review` (6 agent, phản biện chéo) | [ADR-003](architecture/adr-003-db-connection-pooling.md) |

Mỗi bước đọc độc lập được, nhưng nên đi theo thứ tự vì bước sau dùng kết quả của bước trước.

## Cấu trúc thư mục

```text
examples/demo-shop/
├── app/                      # Ứng dụng: FastAPI + Postgres, metric Prometheus, Dockerfile
├── architecture/             # ADR: quyết định kiến trúc và lý do (ADR-003 từ đánh giá đa chiều)
├── infra/terraform/
│   ├── modules/              # network (VPC 3 tầng), eks, rds
│   └── live/dev/             # Gốc Terraform cho môi trường dev (plan offline được)
├── gitops/
│   ├── apps/demo-shop/       # Manifest Kubernetes (kustomize base + overlay dev)
│   ├── platform/             # External Secrets, kube-prometheus-stack, dashboard
│   └── argocd/               # Argo CD Application / AppProject
├── observability/            # Tài liệu SLO, unit test cho rule, runbook
├── incidents/                # Nhật ký sự cố giả lập và postmortem
├── sample-output/            # Kết quả terraform plan thật (chạy offline)
├── steps/                    # Hướng dẫn từng bước
└── scripts/
    ├── setup-claude.sh       # Cài agent vào .claude/ của demo
    ├── setup-copilot.sh      # Cài bản GitHub Copilot vào .github/ của demo
    ├── check-all.sh          # Chạy mọi kiểm tra, không cần AWS
    └── extract-monitoring-config.py
```

## Kiểm tra nhanh (không cần AWS)

```bash
cd examples/demo-shop
bash scripts/check-all.sh
```

Script chạy `terraform fmt/validate/plan`, `kustomize build` + `kubeconform`, `promtool check/test rules`,
`amtool check-config` + kiểm tra route. Công cụ nào chưa cài thì bước đó được **bỏ qua** và ghi rõ.
Cách cài công cụ: [bước 1](steps/01-cai-dat-va-goi-agent.md#3-cài-công-cụ-kiểm-tra).

Kết quả lần chạy gần nhất: `Plan: 63 to add, 0 to change, 0 to destroy`, 19 manifest hợp lệ,
14 rule Prometheus và 4 unit test qua, Alertmanager route đúng receiver.

## Giới hạn của chế độ offline

| Cái gì | Offline kiểm tra được | Offline không kiểm tra được |
|--------|----------------------|-----------------------------|
| Terraform | Cú pháp, kiểu biến, quan hệ giữa tài nguyên, danh sách tài nguyên sẽ tạo | Quota tài khoản, tên đã tồn tại, version EKS / Postgres có được hỗ trợ ở region không, quyền IAM thật, drift |
| Manifest | Đúng schema Kubernetes 1.34 và CRD (Argo CD, External Secrets, Prometheus Operator) | Admission webhook, Pod Security, NetworkPolicy có chặn đúng không (cần cluster thật, ví dụ `kind`) |
| Prometheus rule | Cú pháp, logic burn-rate qua unit test với dữ liệu giả | Metric thật có tồn tại và đúng nhãn không |

Khi có tài khoản AWS, chạy `terraform plan -var offline_plan=false` với **credential chỉ đọc** (AWS SSO) để có plan sát thực tế.
Plan offline luôn là "tạo mới toàn bộ" vì nó không đọc được hạ tầng đang có.

## Giá tham khảo

Nếu bạn apply thật môi trường dev này, chi phí ước tính khoảng **230 USD/tháng** ở ap-southeast-1
(EKS control plane ~73, 2 node t3.medium ~77, NAT Gateway ~43 chưa tính data, RDS db.t4g.micro ~22,
EBS, KMS, Secrets Manager, log ~15). Đây là ước tính sơ bộ của bước review FinOps, hãy kiểm tra lại bằng
AWS Pricing Calculator. Đừng apply nếu bạn chỉ muốn học, plan là đủ.
