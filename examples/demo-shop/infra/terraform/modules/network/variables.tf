variable "name" {
  description = "Tiền tố tên tài nguyên, ví dụ demo-shop-dev."
  type        = string
}

variable "vpc_cidr" {
  description = "Dải IP của VPC. Mỗi subnet là /20 cắt từ dải này."
  type        = string
}

variable "azs" {
  description = "Danh sách AZ. Ghi cứng thay vì dùng data source để plan chạy được khi không có tài khoản AWS."
  type        = list(string)

  validation {
    condition     = length(var.azs) == 3
    error_message = "Module này thiết kế cho đúng 3 AZ."
  }
}

variable "single_nat_gateway" {
  description = "true: 1 NAT cho cả VPC (rẻ, dùng cho dev). false: 1 NAT mỗi AZ (HA, dùng cho prod)."
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  description = "Số ngày giữ VPC flow logs."
  type        = number
  default     = 14
}
