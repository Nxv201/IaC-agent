# MLOps: hạ tầng cho machine learning

Bài này nói về **phần hạ tầng** của machine learning: model chạy ở đâu, trên máy nào, tốn
bao nhiêu. Việc xây và tinh chỉnh model là của data scientist.

## Hai loại công việc rất khác nhau

| | Huấn luyện (training) | Phục vụ (serving / inference) |
|--|----------------------|-------------------------------|
| Đặc điểm | Chạy theo đợt, có thể vài giờ đến vài ngày | Chạy liên tục, trả lời từng request |
| Quan tâm | Tổng thời gian và chi phí | Độ trễ (p95), số request mỗi giây |
| Chịu được gián đoạn? | Có, nếu lưu checkpoint | Không, cần sẵn sàng |
| Máy phù hợp | GPU lớn, có thể dùng **Spot** | GPU vừa đủ, tự co giãn theo traffic |

## GPU rất đắt

Một máy GPU có thể tốn gấp hàng chục lần một máy thường. Vì vậy:

- Bắt đầu từ yêu cầu (kích thước model, độ trễ, lưu lượng), rồi mới chọn máy. Không chọn máy to nhất "cho chắc".
- Mọi nhóm máy GPU có **giới hạn số lượng tối đa** và **tự thu nhỏ khi rảnh**.
- Huấn luyện dùng **Spot** (rẻ hơn nhiều nhưng AWS có thể lấy lại máy bất kỳ lúc nào), kèm **checkpoint** lưu tiến độ lên S3 định kỳ. Bị lấy máy thì chỉ mất vài phút, không mất vài giờ.
- Gắn **taint** cho node GPU để chỉ workload ML được đặt lên đó, tránh service thường chiếm GPU.

## SageMaker hay EKS

| | SageMaker | EKS |
|--|-----------|-----|
| Cách dùng | Dịch vụ quản lý sẵn: training job, endpoint | Tự chạy trên Kubernetes: Karpenter cấp node GPU, KServe / vLLM / Triton để serving |
| Hợp khi | Nhóm nhỏ, muốn ít việc vận hành | Đã có EKS và GitOps, muốn kiểm soát nhiều hơn |
| Đánh đổi | Ít linh hoạt hơn, giá dịch vụ cao hơn | Nhiều việc vận hành hơn |

## Quản lý phiên bản model

Model cũng như artifact phần mềm: lưu trong **model registry** (SageMaker Model Registry,
MLflow), có phiên bản, không ghi đè. Serving trỏ tới một phiên bản cụ thể, không trỏ
"latest", để có thể rollback về phiên bản trước.

## SLO cho inference

Đặt mục tiêu như với API: ví dụ 99% request trả lời dưới 500 ms, tỷ lệ lỗi dưới 0,5%.
Xem [SLI, SLO và error budget](slo-error-budget.md).

## Agent áp dụng thế nào

`mlops-engineer` nhận yêu cầu (model, độ trễ, lưu lượng), chọn SageMaker hoặc EKS kèm lý do,
tính cỡ máy và chi phí GPU mỗi tháng. Sau đó nó chuyển phần node pool, role và bucket cho
`iac-engineer`, phần manifest serving cho `k8s-platform-engineer` review, con số chi phí cho
`finops-analyst`, và SLO cho `sre-engineer`.
