# Репозиторій для Docker-образів
resource "aws_ecr_repository" "main" {
  name = var.ecr_name

  image_scanning_configuration {
    scan_on_push = var.scan_on_push # сканувати образ на вразливості після push
  }
}

data "aws_caller_identity" "current" {}

# Політика доступу: push і pull образів дозволені лише користувачам цього акаунта
resource "aws_ecr_repository_policy" "main" {
  repository = aws_ecr_repository.main.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "AllowAccountPushPull"
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
      Action = [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer",
        "ecr:CompleteLayerUpload",
        "ecr:InitiateLayerUpload",
        "ecr:PutImage",
        "ecr:UploadLayerPart",
      ]
    }]
  })
}
