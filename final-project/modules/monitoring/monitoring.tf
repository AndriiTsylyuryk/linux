resource "kubernetes_namespace_v1" "monitoring" {
  metadata {
    name = var.namespace
  }
}

# Prometheus разом з node-exporter та kube-state-metrics (метрики вузлів, подів і HPA)
resource "helm_release" "prometheus" {
  name       = "prometheus"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "prometheus"
  version    = var.prometheus_chart_version
  namespace  = kubernetes_namespace_v1.monitoring.metadata[0].name
  timeout    = 600

  values = [file("${path.module}/prometheus-values.yaml")]
}

resource "random_password" "grafana" {
  length  = 20
  special = false
}

# Grafana: джерело даних Prometheus та готові дашборди підключені через values
resource "helm_release" "grafana" {
  name       = "grafana"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "grafana"
  version    = var.grafana_chart_version
  namespace  = kubernetes_namespace_v1.monitoring.metadata[0].name
  timeout    = 600

  values = [
    file("${path.module}/grafana-values.yaml"),
    yamlencode({ adminPassword = random_password.grafana.result }),
  ]

  depends_on = [helm_release.prometheus]
}
