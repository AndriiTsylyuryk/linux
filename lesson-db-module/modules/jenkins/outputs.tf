data "kubernetes_secret_v1" "admin" {
  metadata {
    name      = "jenkins"
    namespace = var.namespace
  }

  depends_on = [helm_release.jenkins]
}

data "kubernetes_service_v1" "jenkins" {
  metadata {
    name      = "jenkins"
    namespace = var.namespace
  }

  depends_on = [helm_release.jenkins]
}

output "url" {
  description = "Адреса Jenkins (LoadBalancer отримує ім'я не одразу)"
  value = try(
    "http://${data.kubernetes_service_v1.jenkins.status[0].load_balancer[0].ingress[0].hostname}:8080",
    "ще створюється: kubectl -n ${var.namespace} get svc jenkins",
  )
}

output "admin_password" {
  description = "Пароль користувача admin"
  value       = data.kubernetes_secret_v1.admin.data["jenkins-admin-password"]
  sensitive   = true
}
