resource "aws_ecr_repository" "main" {
  name         = var.ecr_name
  force_delete = true # щоб terraform destroy видаляв репозиторій разом з образами

  image_scanning_configuration {
    scan_on_push = true
  }
}
