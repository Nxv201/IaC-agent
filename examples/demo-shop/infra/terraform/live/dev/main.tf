locals {
  name = "demo-shop-${var.environment}"
}

module "network" {
  source = "../../modules/network"

  name               = local.name
  vpc_cidr           = var.vpc_cidr
  azs                = var.azs
  single_nat_gateway = var.environment != "prod"
}

module "eks" {
  source = "../../modules/eks"

  name                = local.name
  kubernetes_version  = var.kubernetes_version
  subnet_ids          = module.network.app_subnet_ids
  public_access_cidrs = var.eks_public_access_cidrs
  node_instance_types = var.node_instance_types
  node_min_size       = 2
  node_desired_size   = 2
  node_max_size       = 4
}

module "rds" {
  source = "../../modules/rds"

  name                       = local.name
  vpc_id                     = module.network.vpc_id
  subnet_ids                 = module.network.db_subnet_ids
  allowed_security_group_ids = { eks = module.eks.cluster_security_group_id }
  instance_class             = var.db_instance_class
  multi_az                   = var.environment == "prod"
}

# Kho image của ứng dụng.
resource "aws_ecr_repository" "app" {
  name                 = "demo-shop/api"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
  }
}

resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "Giữ 30 image gần nhất"
      selection = {
        tagStatus   = "any"
        countType   = "imageCountMoreThan"
        countNumber = 30
      }
      action = { type = "expire" }
    }]
  })
}

# External Secrets Operator đọc mật khẩu DB từ Secrets Manager qua EKS Pod Identity
# (không có access key, không có mật khẩu trong Git).
data "aws_iam_policy_document" "pod_identity_assume" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "external_secrets" {
  name               = "${local.name}-external-secrets"
  assume_role_policy = data.aws_iam_policy_document.pod_identity_assume.json
}

# Secret cho Alertmanager (webhook Slack) và Grafana (admin dự phòng).
# Terraform chỉ tạo "vỏ" secret; con người nhập giá trị bằng console/CLI để giá trị không vào state.
resource "aws_secretsmanager_secret" "platform" {
  for_each = toset(["alertmanager", "grafana"])

  name                    = "demo-shop/${var.environment}/${each.key}"
  recovery_window_in_days = 7
}

data "aws_iam_policy_document" "read_db_secret" {
  statement {
    actions = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = concat(
      [module.rds.master_user_secret_arn],
      [for s in aws_secretsmanager_secret.platform : s.arn],
    )
  }
}

resource "aws_iam_role_policy" "external_secrets" {
  name   = "read-demo-shop-db-secret"
  role   = aws_iam_role.external_secrets.id
  policy = data.aws_iam_policy_document.read_db_secret.json
}

resource "aws_eks_pod_identity_association" "external_secrets" {
  cluster_name    = module.eks.cluster_name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = aws_iam_role.external_secrets.arn
}
