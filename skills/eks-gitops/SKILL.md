---
name: eks-gitops
description: "Amazon EKS with GitOps: cluster vs in-cluster ownership, Argo CD app-of-apps layout, production workload manifest baseline, Pod Identity / IRSA, Karpenter node pools, External Secrets, NetworkPolicy, PDBs, diffs and server-side dry-runs. Git-only changes."
version: 0.1.0
category: aws
triggers: ["eks", "kubernetes", "k8s", "argo cd", "argocd", "flux", "helm", "kustomize", "karpenter", "irsa", "pod identity"]
used_by: [k8s-platform-engineer, iac-engineer, cicd-engineer, mlops-engineer, sre-engineer, developer-platform-engineer, cloud-architect]
related_skills: [terraform-aws, aws-iam-security, observability]
anti_patterns:
  - "kubectl apply / edit against a GitOps-managed cluster"
  - "Images tagged latest"
  - "Pods without requests, limits or probes"
  - "Static AWS keys in Kubernetes Secrets"
  - "Argo CD auto-prune on prod without review"
---

# EKS and GitOps

## Who owns what

| Layer | Owner | Tool |
|-------|-------|------|
| VPC, EKS control plane, managed node groups, cluster IAM, Pod Identity associations | iac-engineer | Terraform / CloudFormation |
| Karpenter NodePools, add-ons, namespaces, workloads, RBAC, policies | k8s-platform-engineer | Git → Argo CD |
| Image build and tag bump in Git | cicd-engineer | CI |

## GitOps repository layout (app of apps)

```text
gitops/
  bootstrap/root-app.yaml            # Argo CD Application pointing to apps/<env>
  apps/
    dev/  staging/  prod/            # one Application per service or add-on
  platform/                          # add-ons: ingress, cert-manager, external-dns, external-secrets, karpenter
  services/
    orders-api/
      base/                          # Deployment, Service, PDB, NetworkPolicy
      overlays/dev|staging|prod/     # kustomize patches: replicas, resources, image tag
```

Prod Applications: `automated.selfHeal: true`, `prune` only with review (or `syncOptions: [PruneLast=true]`), sync waves for ordering.

## Workload baseline

```yaml
spec:
  replicas: 3
  template:
    spec:
      serviceAccountName: orders-api
      securityContext: { runAsNonRoot: true, seccompProfile: { type: RuntimeDefault } }
      topologySpreadConstraints:
        - { maxSkew: 1, topologyKey: topology.kubernetes.io/zone, whenUnsatisfiable: ScheduleAnyway,
            labelSelector: { matchLabels: { app: orders-api } } }
      containers:
        - name: app
          image: 123456789012.dkr.ecr.ap-southeast-1.amazonaws.com/orders-api@sha256:...
          resources: { requests: { cpu: 250m, memory: 256Mi }, limits: { memory: 512Mi } }
          readinessProbe: { httpGet: { path: /ready, port: 8080 }, periodSeconds: 5 }
          livenessProbe:  { httpGet: { path: /health, port: 8080 }, initialDelaySeconds: 15 }
          securityContext: { allowPrivilegeEscalation: false, readOnlyRootFilesystem: true,
                             capabilities: { drop: [ALL] } }
---
apiVersion: policy/v1
kind: PodDisruptionBudget
spec: { minAvailable: 2, selector: { matchLabels: { app: orders-api } } }
```

Memory limit set; CPU limit optional (avoid throttling latency-sensitive services, rely on requests).

## AWS access from pods

Prefer **EKS Pod Identity** (association created by IaC: cluster + namespace + service account → IAM role). IRSA (OIDC + annotated service account) is the alternative. Never mount access keys.

## Secrets

External Secrets Operator with a `ClusterSecretStore` backed by Secrets Manager; `ExternalSecret` per app. Git holds references, not values.

## Network

Default-deny per namespace, then allow:

```yaml
kind: NetworkPolicy
spec: { podSelector: {}, policyTypes: [Ingress, Egress] }   # default deny
```

Requires a CNI that enforces policies (VPC CNI with network policy enabled, or Calico / Cilium).

## Nodes

Karpenter `NodePool` per workload class (general, spot-tolerant, GPU with taint). Set `limits` (max CPU / GPU) and `disruption` budgets.

## Commands allowed for agents (L1)

`kubectl get/describe/logs/diff`, `kubectl apply --dry-run=server -f`, `kustomize build`, `helm template`, `helm diff upgrade`, `kubeconform`, `argocd app diff`, `argocd app get`.

Never: `kubectl apply/create/edit/patch/delete/scale/drain`, `helm install/upgrade/uninstall`, `argocd app sync/delete`.

## Review checklist

- [ ] Image pinned by digest or immutable tag
- [ ] Requests, memory limit, readiness and liveness probes
- [ ] PDB when replicas > 1; spread across zones
- [ ] Non-root, no privilege escalation, dropped capabilities
- [ ] Pod Identity / IRSA, no static keys; External Secrets for secrets
- [ ] NetworkPolicy present
- [ ] Change is a Git diff with `argocd app diff` output
