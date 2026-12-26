variable "cluster_name" {
  description = "Назва кластера EKS (для Pod Identity)"
  type        = string
}

variable "namespace" {
  description = "Namespace для Jenkins"
  type        = string
  default     = "jenkins"
}

variable "chart_version" {
  description = "Версія Helm-чарта Jenkins"
  type        = string
  default     = "5.15.11"
}

variable "aws_region" {
  description = "Регіон AWS (потрібен Kaniko для входу в ECR)"
  type        = string
}

variable "ecr_repository_url" {
  description = "URL репозиторію ECR, куди pipeline пушить образ"
  type        = string
}

variable "app_repo_url" {
  description = "Git-репозиторій із кодом Django та Jenkinsfile"
  type        = string
}

variable "app_repo_branch" {
  description = "Гілка, яку збирає pipeline"
  type        = string
  default     = "main"
}

variable "jenkinsfile_path" {
  description = "Шлях до Jenkinsfile в репозиторії"
  type        = string
}

variable "chart_repo_url" {
  description = "Git-репозиторій з Helm-чартом, де pipeline оновлює тег образу"
  type        = string
}

variable "chart_values_path" {
  description = "Шлях до values.yaml застосунку в репозиторії чарта"
  type        = string
}

variable "git_username" {
  description = "Користувач GitHub для pipeline"
  type        = string
}

variable "git_token" {
  description = "Personal access token GitHub (права на запис у репозиторій чарта)"
  type        = string
  sensitive   = true
}
