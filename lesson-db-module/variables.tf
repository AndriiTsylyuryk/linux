variable "region" {
  description = "Регіон AWS"
  type        = string
  default     = "eu-north-1"
}

variable "repo_url" {
  description = "Git-репозиторій з кодом Django та Helm-чартом"
  type        = string
  default     = "https://github.com/AndriiTsylyuryk/linux.git"
}

variable "app_branch" {
  description = "Гілка, яку збирає Jenkins"
  type        = string
  default     = "lesson-db-module"
}

variable "chart_branch" {
  description = "Гілка, за якою стежить Argo CD (туди ж Jenkins пушить новий тег)"
  type        = string
  default     = "main"
}

variable "github_username" {
  description = "Користувач GitHub"
  type        = string
}

variable "github_token" {
  description = "Personal access token GitHub з правом запису в репозиторій"
  type        = string
  sensitive   = true
}

variable "use_aurora" {
  description = "true — створити Aurora-кластер, false — звичайну RDS-інстанцію"
  type        = bool
  default     = false
}
