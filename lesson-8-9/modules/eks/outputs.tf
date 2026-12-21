output "cluster_name" {
  description = "Назва кластера"
  value       = aws_eks_cluster.main.name
}

output "cluster_endpoint" {
  description = "API endpoint кластера"
  value       = aws_eks_cluster.main.endpoint
}

output "cluster_certificate_authority" {
  description = "CA кластера (base64) для провайдерів kubernetes і helm"
  value       = aws_eks_cluster.main.certificate_authority[0].data
}
