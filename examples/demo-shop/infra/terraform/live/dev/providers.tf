provider "aws" {
  region = var.region

  # Chế độ plan offline (mặc định cho demo): credential giả, bỏ mọi lời gọi kiểm tra tới AWS.
  # Plan vẫn liệt kê đầy đủ tài nguyên sẽ tạo, nhưng không so với hạ tầng thật.
  # Có tài khoản thật: chạy với -var offline_plan=false và credential CHỈ ĐỌC (AWS SSO).
  access_key                  = var.offline_plan ? "mock-access-key" : null
  secret_key                  = var.offline_plan ? "mock-secret-key" : null
  skip_credentials_validation = var.offline_plan
  skip_requesting_account_id  = var.offline_plan
  skip_metadata_api_check     = var.offline_plan
  skip_region_validation      = var.offline_plan

  default_tags {
    tags = {
      Project     = "demo-shop"
      Environment = var.environment
      Owner       = var.owner
      CostCenter  = var.cost_center
      ManagedBy   = "terraform"
    }
  }
}
