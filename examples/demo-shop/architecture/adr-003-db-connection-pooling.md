# ADR-003: Cách gom kết nối PostgreSQL cho demo-shop

- Trạng thái: Đề xuất (chờ owner team-shop quyết)
- Sinh bởi: workflow `iac-multi-review`, 6 agent, 1 vòng phản biện chéo ([bước 6](../steps/06-danh-gia-da-chieu.md))
- Nguồn: việc #3 của [postmortem INC-2026-12-10](../incidents/2026-12-10-db-connection-exhaustion/postmortem.md)

> Đây là kết quả mẫu cho bài tập. Giá là ước tính sơ bộ, chưa đối chiếu với AWS Pricing Calculator.

## Bối cảnh và ràng buộc

Câu hỏi: **Làm sao để số pod x kết nối mỗi pod không còn làm cạn `max_connections` của RDS, kể cả khi tải tăng 3 lần?**

| Loại | Ràng buộc |
|------|-----------|
| Cứng | Tổng chi phí dev không quá 300 USD/tháng (đang khoảng 230, còn dư khoảng 70) · dữ liệu ở ap-southeast-1 |
| Mềm | Đội 2 người, ít kinh nghiệm vận hành PostgreSQL · SLO availability 99.5% · tải dự kiến gấp 3 trong 12 tháng · không muốn thêm việc trực đêm |
| Giả định | RDS Proxy hỗ trợ engine PostgreSQL 17 và lớp db.t4g.micro ở region này (**chưa xác nhận**, xem điều kiện 1) · app vẫn dùng psycopg 3 |

## Phương án

- **A. Giữ nguyên + rào chắn:** không thêm thành phần. CI chặn `maxReplicas x DB_POOL_MAX > 60`, alarm `DatabaseConnections`.
- **B. RDS Proxy:** proxy do AWS quản lý đứng trước RDS, gom và chia sẻ kết nối; app đổi host sang endpoint của proxy.
- **C. PgBouncer trong EKS:** Deployment 2 replica, chế độ transaction pooling, đội tự vận hành.
- **D. Tăng cỡ RDS lên db.t4g.small:** RAM gấp đôi nên `max_connections` khoảng gấp đôi.

## Ma trận đánh giá

Trọng số theo hồ sơ "đội nhỏ, ngân sách chặt", chỉnh theo sự cố vừa rồi (độ tin cậy từ 15 lên 20, chi phí từ 25 xuống 20):

| Mặt (trọng số) | A. Rào chắn | B. RDS Proxy | C. PgBouncer | D. Tăng cỡ |
|----------------|-------------|--------------|--------------|------------|
| Bảo mật (20) · cloud-security | 4 · không đổi gì | 5 · TLS bắt buộc, secret từ Secrets Manager, có thể dùng IAM auth | 3 · thêm một nơi giữ mật khẩu DB, phải tự vá image | 4 · không đổi bề mặt |
| Độ tin cậy (20) · sre | 2 · chỉ ngăn và báo, tải gấp 3 vẫn chạm trần | 4 · gom kết nối, failover nhanh hơn; thêm vài ms | 3 · 2 replica + PDB, nhưng thêm một chặng tự vận hành | 3 · gấp đôi khoảng trống, chưa đủ cho tải gấp 3 |
| Chi phí (20) · finops | 5 · 0 USD | 4 · khoảng 20-25 USD/tháng (tính theo vCPU của instance) | 4 · khoảng 5 USD trên node có sẵn | 3 · khoảng 20 USD/tháng và tăng tiếp khi phải nâng nữa |
| Vận hành (25) · k8s-platform | 5 · không có gì mới | 5 · AWS quản lý | 2 · tự nâng cấp, tinh chỉnh, giám sát, trực | 5 · không có gì mới |
| Triển khai (10) · iac-engineer | 5 · một script CI + một alarm | 4 · `aws_db_proxy` + target + IAM, rollback = đổi lại host | 3 · manifest, secret, xử lý prepared statement | 5 · một thuộc tính, nhưng single-AZ sẽ gián đoạn vài phút khi đổi |
| Kiến trúc (5) · cloud-architect | 2 · né vấn đề gốc | 4 · đúng chỗ, dùng lại được cho service sau | 3 · linh hoạt nhưng thêm thành phần | 3 · đẩy vấn đề ra sau |
| **Tổng có trọng số (thang 5)** | **4.05** | **4.45** | **2.95** | **3.90** |

## Bất đồng và cách giải quyết

| Chủ đề | Lập trường | Kết quả |
|--------|-----------|---------|
| C có đáng chọn vì rẻ nhất trong các cách sửa thật? | finops chấm C = 4 và ưu tiên C; k8s-platform chấm vận hành C = 2 vì đội 2 người phải tự trực thêm một thành phần | **Giải quyết:** finops đồng ý chênh lệch khoảng 17 USD/tháng nhỏ hơn chi phí thời gian của đội. Ghi điều kiện xem lại: khi có trên 5 service dùng chung DB hoặc đội có người rành PostgreSQL |
| Prepared statement của psycopg 3 với connection pooler | iac-engineer: psycopg 3 tự chuẩn bị statement sau vài lần chạy, có thể xung đột với transaction pooling; sre: rủi ro tương tự với cơ chế "pinning" của RDS Proxy làm giảm hiệu quả gom | **Giải quyết bằng điều kiện:** load test với 6 pod qua proxy trước khi bật ở prod; nếu thấy pinning cao thì đặt `prepare_threshold=None` trong app |
| Phản biện phương án dẫn đầu (B): "12 tháng sau B thất bại vì sao?" | sre (red team): proxy che giấu việc app vẫn mở quá nhiều kết nối, hàng đợi của proxy dài ra thành timeout; chi phí proxy tăng khi nâng cỡ instance | **Điều kiện:** giữ luôn rào chắn của A (CI check + alarm) và thêm alarm trên số kết nối client của proxy |

## Khuyến nghị

**B (RDS Proxy) kết hợp rào chắn của A.** B là phương án duy nhất vừa sửa gốc vấn đề vừa không thêm việc vận hành cho đội 2 người,
trong ngân sách còn dư (khoảng +22 / 70 USD). Rào chắn A gần như không tốn gì và bù cho điểm yếu "che giấu" của B.

**Điều kiện:**
1. iac-engineer xác nhận RDS Proxy hỗ trợ PostgreSQL 17 trên db.t4g.micro ở ap-southeast-1 (tài liệu AWS + plan với credential chỉ đọc). Nếu **không**: chọn D + A.
2. Load test 6 pod qua proxy, p99 tăng không quá 20 ms, không có lỗi timeout.
3. Alarm `ClientConnections` của proxy và `DatabaseConnections` của RDS.

**Độ nhạy:** chuyển 10 điểm trọng số giữa hai mặt bất kỳ, B vẫn dẫn đầu. Trường hợp sát nhất: giảm độ tin cậy xuống 10 và tăng chi phí
(hoặc triển khai) lên 30 / 20, B (4.45) chỉ hơn A (4.35). Nghĩa là nếu đội chấp nhận rủi ro khi tải tăng để tiết kiệm tối đa, A một mình là
lựa chọn hợp lý tạm thời. Lựa chọn phụ thuộc chủ yếu vào việc bạn coi trọng độ tin cậy tới đâu.

## Ý kiến không được chọn (dissent)

finops-analyst vẫn ghi nhận C có tổng chi phí sở hữu thấp nhất **nếu** đội có người vận hành PostgreSQL; giữ lại để xem xét khi đội lớn hơn.

## Xem lại khi

- Tải vượt 3 lần hiện tại, hoặc có thêm service dùng chung database.
- Hóa đơn RDS Proxy vượt 40 USD/tháng.
- Có sự cố liên quan đến proxy (độ trễ, pinning).

Bước tiếp theo nếu owner chọn B: chạy `/iac-infra-change` để thêm `aws_db_proxy` vào `infra/terraform`.
