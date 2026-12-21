terraform {
  required_providers {
    helm       = { source = "hashicorp/helm" }
    random     = { source = "hashicorp/random" }
    kubernetes = { source = "hashicorp/kubernetes" }
  }
}
