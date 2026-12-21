resource "kubernetes_namespace_v1" "jenkins" {
  metadata {
    name = var.namespace
  }
}

# Креденшели GitHub: Jenkins бере їх зі Secret як змінні середовища
resource "kubernetes_secret_v1" "git" {
  metadata {
    name      = "jenkins-git-credentials"
    namespace = kubernetes_namespace_v1.jenkins.metadata[0].name
  }

  data = {
    username = var.git_username
    token    = var.git_token
  }
}

# Агенти Jenkins (Kaniko) отримують право пушити в ECR через EKS Pod Identity
resource "aws_iam_role" "agent" {
  name = "${var.cluster_name}-jenkins-agent-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })
}

resource "aws_iam_role_policy_attachment" "agent_ecr" {
  role       = aws_iam_role.agent.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
}

resource "aws_eks_pod_identity_association" "agent" {
  cluster_name    = var.cluster_name
  namespace       = var.namespace
  service_account = "jenkins-agent" # той самий, що в values.yaml
  role_arn        = aws_iam_role.agent.arn
}

resource "helm_release" "jenkins" {
  name       = "jenkins"
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.chart_version
  namespace  = kubernetes_namespace_v1.jenkins.metadata[0].name
  timeout    = 900

  values = [
    file("${path.module}/values.yaml"),
    yamlencode({
      controller = {
        # JCasC у values.yaml підставляє ці змінні через ${ІМ'Я}
        containerEnv = [
          { name = "GITHUB_USER", valueFrom = { secretKeyRef = { name = kubernetes_secret_v1.git.metadata[0].name, key = "username" } } },
          { name = "GITHUB_TOKEN", valueFrom = { secretKeyRef = { name = kubernetes_secret_v1.git.metadata[0].name, key = "token" } } },
          { name = "AWS_REGION", value = var.aws_region },
          { name = "ECR_REPOSITORY", value = var.ecr_repository_url },
          { name = "APP_REPO_URL", value = var.app_repo_url },
          { name = "APP_REPO_BRANCH", value = var.app_repo_branch },
          { name = "JENKINSFILE_PATH", value = var.jenkinsfile_path },
          { name = "CHART_REPO_URL", value = var.chart_repo_url },
          { name = "CHART_VALUES_PATH", value = var.chart_values_path },
        ]
      }
    }),
  ]

  depends_on = [aws_eks_pod_identity_association.agent]
}
