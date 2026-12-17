environment = "dev"
owner       = "team-shop"
cost_center = "demo"

vpc_cidr = "10.20.0.0/16"
azs      = ["ap-southeast-1a", "ap-southeast-1b", "ap-southeast-1c"]

kubernetes_version = "1.34"

# Thay bằng IP công khai của bạn, ví dụ ["203.0.113.10/32"]. Để rỗng thì chỉ vào được từ trong VPC.
eks_public_access_cidrs = []

node_instance_types = ["t3.medium"]
db_instance_class   = "db.t4g.micro"
