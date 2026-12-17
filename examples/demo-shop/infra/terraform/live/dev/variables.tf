variable "offline_plan" {
  description = "true: plan bằng credential giả, không cần tài khoản AWS (chế độ demo). false: dùng credential thật (chỉ đọc)."
  type        = bool
  default     = true
}

variable "region" {
  type    = string
  default = "ap-southeast-1"
}

variable "environment" {
  type = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment phải là dev, staging hoặc prod."
  }
}

variable "owner" {
  type = string
}

variable "cost_center" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "azs" {
  type = list(string)
}

variable "kubernetes_version" {
  type = string
}

variable "eks_public_access_cidrs" {
  description = "IP văn phòng / VPN được gọi API server. Rỗng = chỉ private."
  type        = list(string)
  default     = []
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}
