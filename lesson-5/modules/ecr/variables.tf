variable "ecr_name" {
  description = "Назва репозиторію ECR"
  type        = string
}

variable "scan_on_push" {
  description = "Сканувати образи на вразливості при push"
  type        = bool
  default     = true
}
