# CI/CD và chiến lược phát hành

## CI và CD

| | Nghĩa | Trả lời câu hỏi |
|--|-------|-----------------|
| **CI** (Continuous Integration) | Mỗi commit được build và test tự động | "Code này có hỏng gì không?" |
| **CD** (Continuous Delivery / Deployment) | Code đã qua CI được đóng gói và đưa tới môi trường | "Làm sao đưa nó tới người dùng an toàn?" |

## Quality gate: dừng sớm, rẻ trước

Pipeline xếp các bước từ nhanh và rẻ tới chậm và đắt, để lỗi bị bắt sớm nhất có thể:

```text
lint, unit test -> build -> quét bảo mật -> integration test -> publish artifact -> deploy
```

Bước nào trượt thì dừng luôn, không chạy tiếp.

## Chuỗi cung ứng phần mềm (supply chain)

Kẻ tấn công có thể nhắm vào **đường đi** của code thay vì chính code. Các biện pháp:

- **OIDC thay vì access key:** pipeline xin AWS một credential ngắn hạn cho đúng repo và nhánh, không lưu key lâu dài.
- **Ghim phiên bản** action / image bên thứ ba theo commit SHA hoặc digest, vì tag có thể bị đổi.
- **SBOM:** danh sách mọi thư viện trong image, để biết ngay mình có bị ảnh hưởng khi có lỗ hổng mới.
- **Ký image** (cosign, AWS Signer): cluster chỉ chạy image có chữ ký hợp lệ.
- **Artifact bất biến:** tag image bằng commit SHA, không ghi đè.

## Chiến lược phát hành

| Chiến lược | Cách làm | Hợp khi | Rollback |
|-----------|----------|---------|----------|
| Rolling | Thay dần từng pod | Dịch vụ stateless, thay đổi tương thích ngược | Deploy lại bản cũ |
| Blue-green | Dựng bản mới song song, chuyển toàn bộ traffic một lần | Cần chuyển và quay lại tức thì | Chuyển traffic về bản cũ |
| Canary | Cho một phần nhỏ traffic (ví dụ 5%) vào bản mới, theo dõi metric rồi tăng dần | Thay đổi rủi ro trên dịch vụ nhiều traffic | Dừng rollout, traffic về bản ổn định |
| Feature flag | Deploy code nhưng tắt tính năng, bật dần bằng cấu hình | Tách việc deploy khỏi việc ra mắt | Tắt flag |

Canary cần biết **"thế nào là tốt"**: tỷ lệ lỗi, độ trễ. Con số đó do `sre-engineer` định
nghĩa từ [SLO](slo-error-budget.md); `cicd-engineer` gắn chúng vào pipeline.

## Agent áp dụng thế nào

- `cicd-engineer` viết pipeline, gắn quality gate, OIDC, ký image. Hiện chưa chọn hệ thống CI, nên agent sẽ hỏi hoặc đưa thiết kế trung lập kèm một ví dụ.
- Lên prod luôn cần một bước duyệt thủ công.
- Pipeline hạ tầng chạy `plan` trên pull request; apply là job riêng, cần duyệt.
