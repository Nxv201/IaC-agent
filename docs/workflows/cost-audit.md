# Workflow kiểm toán chi phí (cost-audit)

Dùng hằng tháng. Nền tảng lý thuyết: [FinOps](../concepts/finops.md).

```text
1 Thu thập → 2 Giải thích biến động → 3 Tìm lãng phí → 4 Độ phủ tag → 5 Xét rủi ro
→ 6 Xếp hạng → 7 Chuyển tiếp
```

## Từng bước và lý do

| # | Bước | Agent | Vì sao có bước này |
|---|------|-------|--------------------|
| 1 | Lấy chi phí kỳ này và kỳ trước theo dịch vụ, account, môi trường, tag | finops-analyst | So sánh mới thấy biến động |
| 2 | Giải thích các khoản tăng / giảm lớn nhất | finops-analyst | Hiểu vì sao tiền tăng quan trọng hơn chỉ biết là nó tăng |
| 3 | Tài nguyên bỏ quên, máy quá lớn, NAT và truyền dữ liệu, độ phủ Savings Plans, GPU rảnh | finops-analyst (+ mlops-engineer cho GPU) | Đây là những chỗ lãng phí phổ biến nhất |
| 4 | Bao nhiêu phần trăm chi phí không có tag | finops-analyst | Chi phí không tag thì không biết của ai |
| 5 | Mỗi cách tiết kiệm đụng tới năng lực (giảm cỡ, Spot, bớt dự phòng) ảnh hưởng SLO thế nào | sre-engineer | Tiết kiệm mà làm sập dịch vụ thì không đáng |
| 6 | Xếp hạng theo: tiền tiết kiệm ÷ (rủi ro × công sức) | finops-analyst | Làm việc đáng nhất trước |
| 7 | Thay đổi trong code → infra-change; mua cam kết và xóa → bạn quyết định | platform-lead | Agent không tự tắt, xóa hay mua gì |

## Ví dụ

```text
Chạy workflow cost-audit cho tháng 2026-11, tất cả môi trường.
```

Điều bạn nhận được: tổng chi phí và mức thay đổi so với tháng trước; ví dụ "chi phí NAT
Gateway tăng mạnh vì các pod kéo image từ ECR qua NAT; thêm VPC endpoint cho ECR và S3 sẽ
giảm phần lớn" (rủi ro thấp, công sức thấp, xếp hạng đầu); danh sách ổ EBS không gắn máy kèm
lệnh xóa để bạn tự quyết.
