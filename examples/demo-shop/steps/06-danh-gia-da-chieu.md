# Bước 6: Nhiều agent cùng đánh giá để chọn giải pháp (workflow multi-review)

Mục tiêu: thấy các agent **phối hợp** để chọn giải pháp tốt nhất với nguồn lực cụ thể. Mỗi agent
nhìn một mặt, chấm điểm độc lập, cãi nhau có bằng chứng ở chỗ bất đồng, rồi tổng hợp thành một
khuyến nghị có lý do. Bạn là người quyết cuối cùng.

Khái niệm: [Các agent phối hợp thế nào](../../../docs/concepts/multi-agent-collaboration.md) ·
workflow: [multi-review](../../../docs/workflows/multi-review.md).

## Bối cảnh

Postmortem ở bước 5 có việc #3: "đánh giá cách gom kết nối database". Có nhiều cách: RDS Proxy,
PgBouncer, tăng cỡ RDS, hoặc chỉ thêm rào chắn. Không có cách nào tốt nhất tuyệt đối: tùy ngân sách,
đội ngũ, SLO. Đây đúng là loại câu hỏi cần nhiều góc nhìn.

## Gõ gì

```text
/iac-multi-review Môi trường: dev (sau đó áp dụng cho prod).
Chọn cách xử lý việc cạn kết nối PostgreSQL của demo-shop (việc #3 trong
incidents/2026-12-10-db-connection-exhaustion/postmortem.md).
Ràng buộc: tổng chi phí dev không quá 300 USD/tháng; đội 2 người, ít kinh nghiệm PostgreSQL,
không muốn thêm việc trực đêm; SLO availability 99.5%; tải dự kiến gấp 3 trong 12 tháng.
Hạ tầng hiện tại ở infra/terraform, manifest ở gitops/.
```

Hoặc nói bằng lời thường, Claude tự chọn workflow này:
`Giúp tôi chọn giữa RDS Proxy, PgBouncer hay tăng cỡ RDS cho demo-shop, với ràng buộc…`

## Điều gì xảy ra (mẫu, rút gọn)

### 1. Phiên chính đăng kế hoạch

```text
Workflow: iac-multi-review · Môi trường: dev (bằng chứng: terraform.tfvars environment=dev)
Giai đoạn: 1 Đóng khung (platform-lead) → 2 Phương án (cloud-architect)
  → 3 Đánh giá song song (cloud-architect, cloud-security-engineer, finops-analyst,
     sre-engineer, k8s-platform-engineer, iac-engineer)
  → 4 Phản biện chéo → 5 Tổng hợp (platform-lead) → 6 Bạn quyết
Dừng hỏi bạn: giai đoạn 6.
```

### 2. Đóng khung và phương án

platform-lead viết ràng buộc **cứng** (ngân sách, region) tách khỏi ràng buộc **mềm** (đội, SLO, tăng trưởng),
và một giả định chưa ai biết chắc: *RDS Proxy có hỗ trợ db.t4g.micro + PostgreSQL 17 ở Singapore không?*

cloud-architect đưa 4 phương án, trong đó có **A: giữ nguyên + rào chắn**. Phương án "làm tối thiểu"
luôn có mặt, để thấy các phương án tốn kém hơn có thật sự đáng không.

### 3. Sáu agent chấm điểm song song

Phiên chính gửi **cùng một bản mô tả** cho 6 subagent trong một lượt, không ai thấy điểm của ai.
Mỗi agent trả về khung `assessment` (điểm 1-5, bằng chứng, rủi ro, điều kiện, độ tự tin, giả định). Ví dụ của finops:

```yaml
assessment:
  agent: finops-analyst
  dimension: cost
  verdict: PASS
  options:
    - { option: A, score: 5, evidence: "không thêm tài nguyên" }
    - { option: B, score: 4, evidence: "RDS Proxy tính theo vCPU-giờ của instance; db.t4g.micro 2 vCPU → khoảng 20-25 USD/tháng" }
    - { option: C, score: 4, evidence: "2 pod PgBouncer 50m CPU / 64Mi trên node có sẵn, khoảng 5 USD" }
    - { option: D, score: 3, evidence: "db.t4g.small khoảng gấp đôi micro, +20 USD và phải nâng tiếp khi tải gấp 3" }
  preferred_option: C
  confidence: medium
  assumptions: ["giá on-demand ap-southeast-1, chưa đối chiếu Pricing Calculator"]
  questions_for_other_agents: ["k8s-platform: vận hành PgBouncer tốn bao nhiêu giờ mỗi tháng?"]
```

### 4. Phản biện chéo

Phiên chính tự phát hiện 2 chỗ bất đồng (lệch từ 2 điểm, hoặc chọn phương án khác nhau) và gửi
lập luận của bên kia cho từng bên:

```text
Bất đồng 1: finops chọn C (rẻ), k8s-platform chấm vận hành C = 2.
  → finops sau khi đọc lập luận: "Chênh khoảng 17 USD/tháng nhỏ hơn vài giờ công mỗi tháng của đội 2 người.
     Đổi lựa chọn sang B. Giữ ghi chú: C đáng xem lại khi đội có người rành PostgreSQL."  → GIẢI QUYẾT

Bất đồng 2: iac-engineer cảnh báo prepared statement của psycopg 3 với connection pooler;
  sre cảnh báo "pinning" của RDS Proxy làm giảm hiệu quả gom.
  → Hai bên thống nhất điều kiện: load test 6 pod qua proxy trước khi lên prod.  → GIẢI QUYẾT BẰNG ĐIỀU KIỆN

Red team (sre) với phương án dẫn đầu B: "12 tháng sau B thất bại vì proxy che giấu việc app vẫn mở quá
  nhiều kết nối, hàng đợi dài ra thành timeout."  → điều kiện: giữ rào chắn của A + alarm số kết nối client.
```

### 5. Tổng hợp

platform-lead nhận mọi đánh giá và kết quả phản biện, rồi trả về ADR:
[architecture/adr-003-db-connection-pooling.md](../architecture/adr-003-db-connection-pooling.md).

| Phương án | Tổng có trọng số |
|-----------|------------------|
| A. Giữ nguyên + rào chắn | 4.05 |
| **B. RDS Proxy** | **4.45** |
| C. PgBouncer trong EKS | 2.95 |
| D. Tăng cỡ RDS | 3.90 |

Khuyến nghị: **B kết hợp rào chắn của A**, với 3 điều kiện (xác nhận RDS Proxy hỗ trợ instance class, load test, alarm).
Kèm phân tích độ nhạy: B vẫn thắng khi xê dịch trọng số, nhưng sát A nếu bạn hạ ưu tiên độ tin cậy.

### 6. Bạn quyết

Workflow dừng ở đây. Nếu bạn chọn B, bước tiếp theo là một thay đổi bình thường:

```text
/iac-infra-change Môi trường: dev. Thêm RDS Proxy cho demo-shop theo ADR-003 (gồm điều kiện 1 và 3).
```

## Vì sao như vậy

- **Ràng buộc quyết định "tốt nhất".** Với một đội 10 người có chuyên gia PostgreSQL, C có thể thắng. Ma trận và trọng số được hiển thị để bạn thấy điều đó, và sửa được.
- **Độc lập trước, đối chất sau.** Nếu finops thấy điểm của k8s-platform trước, nó dễ chấm theo. Vòng đầu tách riêng để có ý kiến thật; vòng phản biện để các ý kiến va nhau có bằng chứng.
- **Không lấy trung bình.** Bất đồng được giải quyết bằng **điều kiện** (load test, alarm), không bị trung hòa thành một con số "ổn ổn".
- **Ý kiến thiểu số được giữ lại** trong ADR (phần Dissent), cùng các tín hiệu khiến quyết định cần xem lại.
- **Không có gì bị thay đổi.** Đây là workflow L1: chỉ đọc code, ước tính và viết ADR. Xây dựng vẫn đi qua `iac-infra-change` với plan, review và cổng như mọi lần.

## Bạn đã học được gì

Bước 1-5 cho thấy từng workflow; bước 6 cho thấy cách các agent **cùng nhau** ra một quyết định khó.
Dùng `/iac-multi-review` bất cứ khi nào bạn hỏi "nên chọn cái nào" cho hạ tầng.
