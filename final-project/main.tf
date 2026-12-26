terraform {
  required_providers {
    aws        = { source = "hashicorp/aws" }
    helm       = { source = "hashicorp/helm" }
    kubernetes = { source = "hashicorp/kubernetes" }
    random     = { source = "hashicorp/random" }
  }
}

provider "aws" {
  region = var.region
}

# Провайдери kubernetes і helm підключаються до кластера, який створює модуль eks
provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.region]
  }
}

provider "helm" {
  kubernetes = {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority)

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name, "--region", var.region]
    }
  }
}

# Підключаємо модуль для S3 та DynamoDB
module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = "terraform-state-bucket-79914576"
  table_name  = "terraform-locks"
}

locals {
  vpc_cidr = "10.0.0.0/16"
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
  cluster_name = "final-project-eks"
  # Вузли в приватних підмережах, назовні вони ходять через NAT Gateway
  subnet_ids = module.vpc.private_subnets
  # t3.medium, бо Jenkins, Argo CD та Django разом не вміщуються на t3.small
  instance_type = "t3.medium"

  depends_on = [module.vpc]
}

# Jenkins у кластері (Helm)
module "jenkins" {
  source = "./modules/jenkins"

  cluster_name       = module.eks.cluster_name
  aws_region         = var.region
  ecr_repository_url = module.ecr.repository_url
  app_repo_url       = var.repo_url
  app_repo_branch    = var.app_branch
  jenkinsfile_path   = "final-project/Django/Jenkinsfile"
  chart_repo_url     = var.repo_url
  chart_values_path  = "final-project/charts/django-app/values.yaml"
  git_username       = var.github_username
  git_token          = var.github_token

  depends_on = [module.eks]
}

# База даних у приватних підмережах: RDS або Aurora залежно від var.use_aurora
module "rds" {
  source = "./modules/rds"

  name                = "final-project-db"
  use_aurora          = var.use_aurora
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnets
  allowed_cidr_blocks = [local.vpc_cidr]
}

# Секретний ключ Django генерується тут і передається Argo CD як параметр Helm, у Git його немає
resource "random_password" "django_secret_key" {
  length  = 50
  special = false
}

# Argo CD у кластері (Helm) та застосунок, який він синхронізує з Git
module "argo_cd" {
  source = "./modules/argo_cd"

  repositories = [{
    name     = "charts"
    url      = var.repo_url
    username = var.github_username
    password = var.github_token
  }]

  applications = [{
    name           = "django-app"
    namespace      = "django"
    repoURL        = var.repo_url
    path           = "final-project/charts/django-app"
    targetRevision = var.chart_branch
    helmParameters = {
      "image.repository"        = module.ecr.repository_url
      "database.host"           = module.rds.endpoint
      "config.POSTGRES_DB"      = module.rds.db_name
      "config.POSTGRES_USER"    = module.rds.username
      "secret.postgresPassword" = module.rds.password
      "secret.djangoSecretKey"  = random_password.django_secret_key.result
    }
  }]

  depends_on = [module.eks]
}

# Prometheus і Grafana (Helm) у namespace monitoring
module "monitoring" {
  source = "./modules/monitoring"

  depends_on = [module.eks]
}
