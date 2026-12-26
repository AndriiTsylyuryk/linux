resource "helm_release" "argocd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = true
  timeout          = 900

  values = [file("${path.module}/values.yaml")]
}

# Локальний чарт створює Application та Repository для Argo CD
resource "helm_release" "applications" {
  name      = "argocd-apps"
  chart     = "${path.module}/charts"
  namespace = var.namespace

  values = [sensitive(yamlencode({
    applications = var.applications
    repositories = var.repositories
  }))]

  depends_on = [helm_release.argocd] # CRD Application з'являються разом з Argo CD
}
