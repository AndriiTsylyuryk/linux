variable "cluster_name" {
  description = "Назва кластера EKS"
  type        = string
}

variable "subnet_ids" {
  description = "Підмережі для кластера та вузлів"
  type        = list(string)
}

variable "instance_type" {
  description = "Тип EC2-інстансів для вузлів"
  type        = string
}
