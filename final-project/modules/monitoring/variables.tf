variable "namespace" {
  description = "Namespace для Prometheus і Grafana"
  type        = string
  default     = "monitoring"
}

variable "prometheus_chart_version" {
  description = "Версія Helm-чарта Prometheus"
  type        = string
  default     = "31.3.1"
}

variable "grafana_chart_version" {
  description = "Версія Helm-чарта Grafana"
  type        = string
  default     = "10.5.15"
}
