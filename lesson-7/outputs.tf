output "s3_bucket_name" {
  description = "Назва S3-бакета для стейтів"
  value       = module.s3_backend.s3_bucket_name
}

output "dynamodb_table_name" {
  description = "Назва таблиці DynamoDB для блокування стейтів"
  value       = module.s3_backend.dynamodb_table_name
}

output "vpc_id" {
  description = "ID VPC"
  value       = module.vpc.vpc_id
}

output "ecr_repository_url" {
  description = "URL репозиторію ECR"
  value       = module.ecr.repository_url
}

output "eks_cluster_name" {
  description = "Назва кластера EKS"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "API endpoint кластера"
  value       = module.eks.cluster_endpoint
}
