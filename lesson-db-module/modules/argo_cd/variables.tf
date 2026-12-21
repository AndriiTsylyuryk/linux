variable "namespace" {
  description = "Namespace для Argo CD"
  type        = string
  default     = "argocd"
}

variable "chart_version" {
  description = "Версія Helm-чарта Argo CD"
  type        = string
  default     = "10.20.12"
}

variable "applications" {
  description = "Застосунки, за якими стежить Argo CD"
  type = list(object({
    name           = string
    namespace      = string
    repoURL        = string
    path           = string
    targetRevision = string
    helmParameters = map(string)
  }))
}

variable "repositories" {
  description = "Git-репозиторії для Argo CD (логін і токен потрібні лише для приватних)"
  type = list(object({
    name     = string
    url      = string
    username = string
    password = string
  }))
  default   = []
  sensitive = true
}
