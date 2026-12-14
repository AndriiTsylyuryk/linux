output "cluster_name" {
  description = "Назва кластера"
  value       = aws_eks_cluster.main.name
}

output "cluster_endpoint" {
  description = "API endpoint кластера"
  value       = aws_eks_cluster.main.endpoint
}
