output "endpoint" {
  description = "Адреса для запису: endpoint кластера Aurora або адреса RDS-інстанса"
  value       = var.use_aurora ? aws_rds_cluster.this[0].endpoint : aws_db_instance.this[0].address
}

output "reader_endpoint" {
  description = "Адреса для читання (лише Aurora, інакше null)"
  value       = var.use_aurora ? aws_rds_cluster.this[0].reader_endpoint : null
}

output "port" {
  description = "Порт БД"
  value       = 5432
}

output "db_name" {
  description = "Назва БД"
  value       = var.db_name
}

output "username" {
  description = "Майстер-користувач"
  value       = var.username
}

output "password" {
  description = "Пароль майстер-користувача (заданий або згенерований)"
  value       = local.password
  sensitive   = true
}

output "security_group_id" {
  description = "ID Security Group БД"
  value       = aws_security_group.this.id
}

output "subnet_group_name" {
  description = "Назва DB Subnet Group"
  value       = aws_db_subnet_group.this.name
}

output "parameter_group_name" {
  description = "Назва Parameter Group"
  value       = aws_db_parameter_group.this.name
}
