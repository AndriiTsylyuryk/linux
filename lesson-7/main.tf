provider "aws" {
  region = "eu-north-1"
}

# Підключаємо модуль для S3 та DynamoDB
module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "terraform-state-bucket-79914576"
  table_name  = "terraform-locks"
}

# Підключаємо модуль для VPC
module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = "10.0.0.0/16"
  public_subnets     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnets    = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  availability_zones = ["eu-north-1a", "eu-north-1b", "eu-north-1c"]
  vpc_name           = "vpc"
}

# Репозиторій для Docker-образу Django
module "ecr" {
  source   = "./modules/ecr"
  ecr_name = "django-app"
}

# Кластер Kubernetes у вже створеній VPC
module "eks" {
  source       = "./modules/eks"
  cluster_name = "lesson-7-eks"
  # shortcut: вузли в публічних підмережах, бо NAT Gateway немає; для продакшену — приватні + NAT
  subnet_ids    = module.vpc.public_subnets
  instance_type = "t3.small"

  depends_on = [module.vpc] # вузлам потрібні маршрути в інтернет
}
