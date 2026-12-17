variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  description = "Subnet tầng db (không có route ra Internet)."
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Security group được phép kết nối cổng 5432. Map có key cố định (ví dụ eks) để plan chạy được khi ID chưa biết."
  type        = map(string)
}

variable "engine_major_version" {
  type    = string
  default = "17"
}

variable "instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "allocated_storage_gb" {
  type    = number
  default = 20
}

variable "multi_az" {
  description = "false ở dev để tiết kiệm; true ở prod."
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  type    = number
  default = 7
}

variable "db_name" {
  type    = string
  default = "shop"
}

variable "master_username" {
  type    = string
  default = "shop_admin"
}
