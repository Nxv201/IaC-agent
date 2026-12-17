output "endpoint" {
  value = aws_db_instance.this.address
}

output "port" {
  value = aws_db_instance.this.port
}

output "master_user_secret_arn" {
  description = "ARN secret trong Secrets Manager chứa mật khẩu. Ứng dụng đọc qua External Secrets."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}
