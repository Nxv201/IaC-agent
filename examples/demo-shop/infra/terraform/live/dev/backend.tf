# Demo dùng state cục bộ để `terraform plan` chạy được mà không cần tài khoản AWS.
#
# Dự án thật: thay bằng S3 backend có khóa (xem skills/terraform-aws/SKILL.md):
#
# terraform {
#   backend "s3" {
#     bucket       = "<tên-bucket-tfstate>"
#     key          = "dev/demo-shop/terraform.tfstate"
#     region       = "ap-southeast-1"
#     encrypt      = true
#     use_lockfile = true
#   }
# }
