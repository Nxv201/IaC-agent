variable "name" {
  description = "Tên cluster, ví dụ demo-shop-dev."
  type        = string
}

variable "kubernetes_version" {
  description = "Phiên bản Kubernetes của EKS. Kiểm tra bản đang được hỗ trợ chuẩn trước khi đổi."
  type        = string
}

variable "subnet_ids" {
  description = "Subnet private (tầng app) cho control plane ENI và node."
  type        = list(string)
}

variable "public_access_cidrs" {
  description = "CIDR được gọi API server qua Internet. Danh sách rỗng = chỉ truy cập private."
  type        = list(string)
  default     = []

  validation {
    condition     = !contains(var.public_access_cidrs, "0.0.0.0/0")
    error_message = "Không mở API server cho 0.0.0.0/0."
  }
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND hoặc SPOT."
  type        = string
  default     = "ON_DEMAND"
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "log_retention_days" {
  type    = number
  default = 14
}
