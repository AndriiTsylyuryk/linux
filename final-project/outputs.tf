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

output "jenkins_url" {
  description = "Адреса Jenkins"
  value       = module.jenkins.url
}

output "jenkins_admin_password" {
  description = "Пароль admin у Jenkins"
  value       = module.jenkins.admin_password
  sensitive   = true
}

output "argocd_url" {
  description = "Адреса Argo CD"
  value       = module.argo_cd.url
}

output "argocd_admin_password" {
  description = "Початковий пароль admin в Argo CD"
  value       = module.argo_cd.admin_password
  sensitive   = true
}

output "rds_endpoint" {
  description = "Адреса бази даних"
  value       = module.rds.endpoint
}

output "rds_password" {
  description = "Пароль майстер-користувача БД"
  value       = module.rds.password
  sensitive   = true
}

output "grafana_admin_password" {
  description = "Пароль admin у Grafana (доступ: kubectl port-forward svc/grafana 3000:80 -n monitoring)"
  value       = module.monitoring.grafana_admin_password
  sensitive   = true
}
