data "kubernetes_secret_v1" "admin" {
  metadata {
    name      = "argocd-initial-admin-secret"
    namespace = var.namespace
  }

  depends_on = [helm_release.argocd]
}

data "kubernetes_service_v1" "server" {
  metadata {
    name      = "argocd-server"
    namespace = var.namespace
  }

  depends_on = [helm_release.argocd]
}

output "url" {
  description = "Адреса Argo CD (LoadBalancer отримує ім'я не одразу)"
  value = try(
    "http://${data.kubernetes_service_v1.server.status[0].load_balancer[0].ingress[0].hostname}",
    "ще створюється: kubectl -n ${var.namespace} get svc argocd-server",
  )
}

output "admin_password" {
  description = "Початковий пароль користувача admin"
  value       = data.kubernetes_secret_v1.admin.data["password"]
  sensitive   = true
}
