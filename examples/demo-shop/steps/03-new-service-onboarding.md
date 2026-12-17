# Bước 3: Đưa demo-shop lên Kubernetes bằng GitOps (workflow new-service-onboarding)

Mục tiêu: có manifest Kubernetes đúng chuẩn production và Argo CD Application để cluster tự
đồng bộ từ Git. Agent kiểm tra bằng `kustomize build` và `kubeconform` (không cần cluster).

```text
1 Yêu cầu → 2 Thiết kế → 3 Khung repo → 4 Hạ tầng → 5 Cluster → 6 Pipeline → 7 Độ tin cậy → 8 Review → 9 Sẵn sàng → 10 Promote
```

Giải thích workflow: [docs/workflows/new-service-onboarding.md](../../../docs/workflows/new-service-onboarding.md).
Khái niệm GitOps: [docs/concepts/gitops.md](../../../docs/concepts/gitops.md).

## Gõ gì

```text
Chạy workflow new-service-onboarding cho service demo-shop. Môi trường: dev.
- Code ở app/ (FastAPI, cổng 8080, /healthz, /readyz, /metrics). Image ở ECR demo-shop/api.
- Owner: team-shop. Dữ liệu: đơn hàng, mức nội bộ (không có thẻ thanh toán).
- Tải: dưới 50 request/giây, p99 mong muốn dưới 300 ms.
- Hạ tầng đã có từ bước infra-change (infra/terraform). Mật khẩu DB ở Secrets Manager do RDS quản lý.
- Manifest đặt ở gitops/apps/demo-shop (kustomize base + overlay dev), Argo CD Application ở gitops/argocd.
Bỏ qua giai đoạn pipeline (chưa có CI/CD), ghi lại là việc còn thiếu.
```

## Agent trả về (mẫu, rút gọn)

### Giai đoạn 1-4: yêu cầu, thiết kế, khung, hạ tầng

```text
platform-lead: owner team-shop, dữ liệu mức internal → đủ điều kiện tiếp tục.
cloud-architect: runtime EKS (theo ADR-001), exposure internal qua ingress, HA: 2 pod trải 2 AZ, RTO 30 phút.
developer-platform-engineer: chưa có golden path template → ghi "platform improvement: template FastAPI".
iac-engineer: hạ tầng cần thiết đã có trong plan bước 2 (ECR, RDS, secret, pod identity cho External Secrets).
```

### Giai đoạn 5: k8s-platform-engineer viết manifest

| File | Nội dung | Vì sao |
|------|----------|--------|
| [namespace.yaml](../gitops/apps/demo-shop/base/namespace.yaml) | Namespace với Pod Security `restricted` | Cluster từ chối pod chạy root / privileged ngay từ đầu |
| [deployment.yaml](../gitops/apps/demo-shop/base/deployment.yaml) | 2 replica, rolling update `maxUnavailable: 0`, probe, requests/limits, non-root, read-only rootfs, trải đều AZ | Deploy không làm giảm số pod sẵn sàng; pod lỗi DB thì không nhận traffic (`/readyz`) |
| [hpa.yaml](../gitops/apps/demo-shop/base/hpa.yaml) | 2 tới 6 pod theo CPU 70% | `maxReplicas` bị giới hạn bởi số kết nối DB (xem ghi chú trong file) |
| [pdb.yaml](../gitops/apps/demo-shop/base/pdb.yaml) | Luôn còn ít nhất 1 pod | Nâng cấp node không làm sập service |
| [networkpolicy.yaml](../gitops/apps/demo-shop/base/networkpolicy.yaml) | Chỉ nhận từ ingress và Prometheus; chỉ ra DNS và subnet db cổng 5432 | Pod bị chiếm cũng không gọi ra Internet được |
| [externalsecret.yaml](../gitops/apps/demo-shop/base/externalsecret.yaml) | Lấy username/password từ secret RDS, dựng `DATABASE_URL` | Không có mật khẩu trong Git |
| [servicemonitor.yaml](../gitops/apps/demo-shop/base/servicemonitor.yaml) | Prometheus cào `/metrics` | Cần cho SLO ở bước 4 |
| [overlays/dev](../gitops/apps/demo-shop/overlays/dev/) | Image ECR với tag cố định `1.2.0`, endpoint RDS và ARN secret | Mỗi môi trường chỉ khác nhau ở overlay |
| [argocd/app-demo-shop-dev.yaml](../gitops/argocd/app-demo-shop-dev.yaml) | Application tự sync ở dev, `prune` + `selfHeal` | Git là nguồn sự thật; sửa tay trên cluster sẽ bị trả lại |
| [argocd/project-demo-shop.yaml](../gitops/argocd/project-demo-shop.yaml) | AppProject chỉ cho deploy vào namespace demo-shop | Một Application cấu hình sai không phá được namespace khác |

Kiểm tra agent tự chạy:

```bash
kustomize build gitops/apps/demo-shop/overlays/dev | kubeconform -strict -summary \
  -schema-location default \
  -schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
# Summary: 10 resources found in 1 file - Valid: 10, Invalid: 0, Errors: 0, Skipped: 0
```

Nếu có cluster dev, agent sẽ chạy thêm `kubectl diff -k gitops/apps/demo-shop/overlays/dev` (L1, chỉ xem khác biệt).

### Giai đoạn 6: pipeline (bỏ qua)

```text
cicd-engineer: SKIPPED theo yêu cầu. Việc còn thiếu: build + scan + push ECR qua OIDC,
cập nhật newTag trong overlays/dev bằng commit. Đến lúc đó, bạn sửa newTag bằng tay.
```

### Giai đoạn 8-9: review và sẵn sàng

```text
cloud-security-engineer: PASS
  - Pod non-root, drop ALL capabilities, read-only rootfs, seccomp RuntimeDefault, không mount SA token.
  - NetworkPolicy default deny; cần VPC CNI bật enableNetworkPolicy (đã có trong module eks).
finops-analyst: +0 USD (chạy trên node có sẵn; 2 pod x 100m CPU / 128Mi).
sre-engineer (readiness):
  [OK]  probe, PDB, HPA, trải AZ, rollback = revert commit trong Git
  [GAP] chưa có SLO và cảnh báo → làm ở bước 4 (observability-setup, slo-definition)
  [GAP] chưa kiểm tra khôi phục từ backup RDS → ticket cho iac-engineer
change-gatekeeper: PASS cho dev; prod BLOCKED tới khi hết 2 GAP trên.

commands_for_human:
# dev: một lần, sau khi Argo CD đã cài trong cluster
kubectl apply -f gitops/argocd/project-demo-shop.yaml -f gitops/argocd/app-demo-shop-dev.yaml
# Sau đó mọi thay đổi đi qua PR vào main; Argo CD tự đồng bộ.
```

## Vì sao như vậy

- **Agent không `kubectl apply` manifest ứng dụng.** Với GitOps, "deploy" nghĩa là merge PR; Argo CD làm phần còn lại. Lệnh `kubectl apply` duy nhất là để đăng ký Application lần đầu, và do bạn chạy.
- **Rollback = `git revert`.** Vì trạng thái cluster bám theo Git, quay lại commit trước là quay lại phiên bản trước. Bạn sẽ dùng điều này ở bước 5.
- **Giới hạn được viết ngay trong manifest** (comment ở `hpa.yaml`, `networkpolicy.yaml`): người sửa sau đọc được lý do mà không cần tìm tài liệu.

Tiếp theo: [Bước 4: Giám sát và SLO](04-observability-slo.md).
