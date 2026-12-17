# Các agent phối hợp với nhau thế nào

## Vì sao cần nhiều agent cho một quyết định

Một giải pháp hạ tầng "tốt" luôn là tốt **so với một nguồn lực cụ thể**: ngân sách bao nhiêu,
đội mấy người, ai trực đêm, SLO bao nhiêu, dữ liệu có nhạy cảm không. Cùng một yêu cầu
"thêm database", câu trả lời đúng cho một startup 2 người khác hẳn câu trả lời cho một ngân hàng.

Mỗi chuyên môn nhìn thấy một mặt:

| Góc nhìn | Agent | Hỏi gì |
|----------|-------|--------|
| Kiến trúc | cloud-architect | Có hợp với nền tảng, có đơn giản không? |
| Bảo mật | cloud-security-engineer | Có mở thêm đường tấn công, rò dữ liệu không? |
| Chi phí | finops-analyst | Tốn bao nhiêu bây giờ và khi tải tăng? |
| Độ tin cậy | sre-engineer | Hỏng thì sao, ảnh hưởng SLO thế nào, phục hồi bao lâu? |
| Vận hành | k8s-platform-engineer, cloud-ops-engineer | Ai nâng cấp, ai trực, đội có kham nổi không? |
| Triển khai | iac-engineer, cicd-engineer | Viết thành code, plan, rollback có an toàn không? |
| Tuân thủ | cloud-governance-engineer | Có vi phạm luật của tổ chức không? |

Một agent đơn lẻ (hay một người đơn lẻ) dễ tối ưu một mặt và bỏ quên mặt khác. Cho nhiều agent
cùng nhìn, rồi buộc họ đối chiếu với nhau, là cách đưa mọi đánh đổi ra ánh sáng trước khi quyết.

## Ai điều phối

```text
Bạn ──giao việc một lần──▶ Phiên chính của Claude Code (người điều phối)
                              │  đọc skill workflow, ví dụ iac-infra-change
                              ├─▶ platform-lead (subagent): lập kế hoạch, ràng buộc
                              ├─▶ cloud-architect (subagent): phương án
                              ├─▶ iac-engineer (subagent): code + plan
                              ├─▶ security ∥ finops ∥ sre (3 subagent song song): đánh giá độc lập
                              ├─▶ phản biện chéo nếu bất đồng
                              ├─▶ platform-lead: tổng hợp, ma trận đánh đổi
                              └─▶ change-gatekeeper: cổng cuối
                              ▼
                     Bạn duyệt / tự apply
```

- **Subagent** là một agent chạy trong ngữ cảnh riêng: nó chỉ thấy phần việc được giao, làm xong
  thì trả kết quả có cấu trúc. Nhờ vậy mỗi agent tập trung, và nhiều agent chạy song song được.
- **Phiên chính điều phối, không phải platform-lead.** platform-lead cố ý **không** có công cụ gọi
  agent khác. Nó lập kế hoạch và tổng hợp; phiên chính thực hiện kế hoạch.

### Vì sao chọn cách này

| Cách | Ưu | Nhược | Chọn? |
|------|----|-------|-------|
| Phiên chính điều phối (đang dùng) | Bạn thấy từng bước, mọi cổng kiểm tra ở một chỗ, dễ dừng và tiếp tục, giới hạn L1 áp dụng đồng đều | Phiên chính phải đọc skill điều phối | **Có** |
| platform-lead tự gọi agent khác (lồng nhau) | Một lệnh là xong | Các bước bên trong khó thấy, khó dừng giữa chừng, tốn token gấp bội, lỗi ở tầng sâu khó lần | Không |
| Bạn tự gọi từng agent | Kiểm soát tuyệt đối | Chậm, dễ quên bước review | Chỉ khi học hoặc làm việc nhỏ |

Claude Code có cho subagent gọi subagent khác (lồng tối đa 3 tầng), nên cách thứ hai làm được.
Nhưng với hạ tầng, **minh bạch và kiểm soát quan trọng hơn tiện**: một bước apply nhầm môi trường
đắt hơn nhiều lần so với vài câu lệnh tiết kiệm được.

## Mẫu "đánh giá đa chiều" (multi-review)

Dùng khi có **nhiều cách làm** và cần chọn cách tốt nhất với nguồn lực cụ thể. Gọi bằng
`/iac-multi-review` hoặc nói "giúp tôi chọn giữa A và B, ngân sách…, đội…". Chi tiết từng bước:
[workflow multi-review](../workflows/multi-review.md).

```text
1 Đóng khung: câu hỏi + ràng buộc cứng / mềm + giả định
2 Phương án: 2-4 phương án thật, luôn có "giữ nguyên / làm tối thiểu"
3 Đánh giá song song và độc lập: mỗi chuyên gia chấm điểm mặt của mình, kèm bằng chứng
4 Phản biện chéo: chỗ nào bất đồng thì đưa lập luận của bên kia cho từng bên trả lời
5 Tổng hợp: loại phương án vi phạm ràng buộc cứng → trọng số → ma trận → kiểm tra độ nhạy → ADR
6 Bạn quyết
```

## Lý thuyết đằng sau

Mỗi bước dựa trên một ý tưởng đã được dùng lâu trong ra quyết định kỹ thuật:

| Ý tưởng | Nói ngắn | Áp dụng ở đâu |
|---------|----------|---------------|
| **Đánh giá độc lập trước** (trí tuệ đám đông) | Một nhóm chỉ thông minh hơn từng người khi các ý kiến **độc lập**. Nghe ý người khác trước thì bị "neo" theo, sai lệch cùng chiều | Bước 3: các agent không thấy kết quả của nhau ở vòng đầu |
| **Phương pháp Delphi** | Chuyên gia trả lời riêng, xem lập luận của nhau, rồi sửa hoặc giữ ý kiến qua vài vòng | Bước 4: tối đa 2 vòng phản biện, rồi đưa phần bất đồng cho người quyết |
| **Red team / "pre-mortem"** | Giả định phương án đang được ưa thích đã thất bại, hỏi "vì sao?" | Bước 4: một agent được giao phản biện phương án dẫn đầu |
| **Ràng buộc cứng trước, tối ưu sau** (satisficing) | Phương án vi phạm ngân sách hay luật thì loại, dù điểm cao | Bước 5: lọc trước khi tính điểm |
| **Ra quyết định đa tiêu chí** (MCDA, tổng có trọng số) | Chấm từng tiêu chí, nhân trọng số theo ưu tiên của tổ chức | Bước 5: trọng số suy ra từ ràng buộc, hiển thị rõ để bạn sửa |
| **ATAM** (phân tích đánh đổi kiến trúc) | Tìm "điểm nhạy" và "điểm đánh đổi": quyết định nào làm tốt mặt này nhưng hại mặt kia | Bước 5: kiểm tra độ nhạy, nếu đổi trọng số ±10 mà người thắng đổi thì nói rõ "lựa chọn sát nút" |
| **AWS Well-Architected** | 6 trụ cột: vận hành, bảo mật, độ tin cậy, hiệu năng, chi phí, bền vững | Các góc nhìn của bảng đánh giá |
| **ADR** (ghi lại quyết định kiến trúc) | Ghi lý do, phương án bị loại, điều kiện xem lại | Đầu ra cuối cùng, kèm cả ý kiến bất đồng |

### Vì sao không lấy trung bình

Nếu bảo mật chấm 1 (rủi ro nghiêm trọng) và chi phí chấm 5, trung bình là 3, trông "ổn".
Thực tế đó là một rủi ro bảo mật bị che đi. Vì vậy:

- Bất đồng lớn (lệch từ 2 điểm) **bắt buộc** qua phản biện chéo.
- `BLOCK` của bảo mật không bị điểm khác bù trừ.
- Ý kiến thiểu số được giữ trong ADR ("Dissent"), vì nhiều sự cố sau này đúng là điều mà một người
  từng cảnh báo.

## Khung đánh giá mỗi agent trả về

Định nghĩa trong skill [`iac-preamble`](../../skills/iac-preamble/SKILL.md#assessment-format-multi-perspective-reviews):

```yaml
assessment:
  agent: finops-analyst
  dimension: cost
  verdict: PASS_WITH_CONDITIONS
  options:
    - option: B
      score: 4
      evidence: "RDS Proxy tính theo vCPU của instance, tối thiểu 2 vCPU…"
      risks: [{ risk: "...", likelihood: low, impact: medium }]
      conditions: ["xem lại khi đổi instance class"]
  preferred_option: B
  confidence: medium
  assumptions: ["traffic tăng 3 lần trong 12 tháng"]
  questions_for_other_agents: ["sre: Proxy thêm bao nhiêu ms độ trễ?"]
```

Có khung chung thì phiên chính mới so được các agent với nhau, phát hiện bất đồng một cách máy móc,
và dựng ma trận mà không phải diễn giải văn xuôi.

## Chi phí của phối hợp

Mỗi agent thêm vào là thêm thời gian và token. Quy tắc: **chỉ gọi agent nếu câu trả lời của nó có
thể thay đổi quyết định**. Thay đổi nhỏ ở dev: 1-2 người review là đủ. Prod, database, IAM, mở ra
Internet: dùng đủ bảng.

## Xem ví dụ

[Demo bước 6](../../examples/demo-shop/steps/06-danh-gia-da-chieu.md): chọn cách gom kết nối database
cho demo-shop sau sự cố, với 5 agent, một vòng phản biện chéo và ADR kết quả.
