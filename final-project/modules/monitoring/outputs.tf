output "namespace" {
  description = "Namespace з Prometheus і Grafana"
  value       = kubernetes_namespace_v1.monitoring.metadata[0].name
}

output "grafana_admin_password" {
  description = "Пароль admin у Grafana"
  value       = random_password.grafana.result
  sensitive   = true
}
