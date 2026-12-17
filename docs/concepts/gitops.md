# GitOps

## Ý tưởng chính

**Git là nguồn sự thật duy nhất** cho những gì chạy trong cluster. Bạn không chạy
`kubectl apply` vào cluster nữa. Bạn sửa file trong Git, và một công cụ chạy bên trong
cluster (Argo CD hoặc Flux) liên tục kéo Git về và làm cho cluster giống hệt Git.

```text
Bạn sửa manifest  ->  Pull request  ->  Review  ->  Merge vào Git
                                                       │
                                       Argo CD / Flux thấy thay đổi
                                                       │
                                           Cluster được cập nhật
```

## Lợi ích

- **Mọi thay đổi đều có review và lịch sử**, giống code ứng dụng.
- **Rollback bằng `git revert`**: hoàn tác commit, Argo CD tự đưa cluster về trạng thái cũ.
- **Tự sửa drift**: ai đó sửa tay trong cluster, Argo CD phát hiện và (nếu bật self-heal) đưa về đúng Git.
- **Không cần cấp quyền ghi cluster cho CI hay cho người**: chỉ Argo CD có quyền đó.

## Khái niệm cần biết

| Từ | Nghĩa |
|----|-------|
| Sync | Đưa cluster về đúng trạng thái trong Git |
| OutOfSync | Cluster khác Git |
| Self-heal | Tự sync lại khi có người sửa tay |
| Prune | Xóa tài nguyên không còn trong Git (cần cẩn thận) |
| Application (Argo CD) | Một đơn vị triển khai: đường dẫn trong Git → namespace trong cluster |

## Ranh giới với CI/CD

Pipeline CI build image, đẩy lên ECR, rồi **chỉ cập nhật tag image trong repo GitOps**.
Việc đưa lên cluster là của Argo CD. Nhờ vậy pipeline không cần quyền vào cluster.

## Agent áp dụng thế nào

- `k8s-platform-engineer` bị cấm `kubectl apply/edit/patch/delete` vào cluster; mọi thay đổi là một diff trong Git, kèm `kubectl diff` hoặc `argocd app diff` để chứng minh sẽ đổi gì.
- `cicd-engineer` dừng ở bước cập nhật tag trong repo GitOps.
- Xóa namespace, CRD, PersistentVolume được coi là L4: chỉ con người làm.
