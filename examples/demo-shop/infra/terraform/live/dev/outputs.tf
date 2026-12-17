output "vpc_id" {
  value = module.network.vpc_id
}

output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "db_endpoint" {
  value = module.rds.endpoint
}

output "db_secret_arn" {
  value = module.rds.master_user_secret_arn
}

output "ecr_repository_url" {
  value = aws_ecr_repository.app.repository_url
}
