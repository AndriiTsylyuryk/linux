variable "name" {
  description = "Назва БД; з неї складаються імена всіх ресурсів модуля"
  type        = string
}

variable "use_aurora" {
  description = "true — Aurora-кластер (writer + за потреби reader), false — одна звичайна RDS-інстанція"
  type        = bool
  default     = false
}

variable "engine" {
  description = "Рушій БД. null — postgres для RDS і aurora-postgresql для Aurora"
  type        = string
  default     = null

  validation {
    condition     = var.engine == null ? true : contains(["postgres", "aurora-postgresql"], var.engine)
    error_message = "Підтримуються лише postgres та aurora-postgresql (параметри max_connections, log_statement, work_mem є в PostgreSQL)."
  }
}

variable "engine_version" {
  description = "Версія рушія, можна лише мажорну (17). null — 17 для RDS і 16 для Aurora"
  type        = string
  default     = null
}

variable "instance_class" {
  description = "Клас інстанса. null — db.t3.micro для RDS і db.t3.medium для Aurora (мінімальний клас Aurora)"
  type        = string
  default     = null
}

variable "multi_az" {
  description = "RDS: standby-репліка в іншій зоні. Aurora: додатковий reader-інстанс"
  type        = bool
  default     = false
}

variable "allocated_storage" {
  description = "Розмір диска в ГБ (лише для звичайної RDS; Aurora росте сама)"
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Назва БД, яка створюється разом з кластером"
  type        = string
  default     = "appdb"
}

variable "username" {
  description = "Майстер-користувач (admin у PostgreSQL зарезервовано)"
  type        = string
  default     = "dbadmin"
}

variable "password" {
  description = "Пароль майстер-користувача. null — модуль генерує випадковий (виводиться в output password)"
  type        = string
  default     = null
  sensitive   = true
}

variable "vpc_id" {
  description = "ID VPC, у якій створюється Security Group"
  type        = string
}

variable "subnet_ids" {
  description = "Підмережі для DB Subnet Group (мінімум 2 у різних зонах), зазвичай приватні"
  type        = list(string)
}

variable "allowed_cidr_blocks" {
  description = "CIDR, яким дозволено підключатися до БД на порт 5432"
  type        = list(string)
  default     = []
}

variable "publicly_accessible" {
  description = "Чи мати БД публічну адресу"
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Скільки днів зберігати автоматичні бекапи"
  type        = number
  default     = 1
}

variable "skip_final_snapshot" {
  description = "Не робити фінальний снапшот при видаленні (true зручно для навчання, у проді — false)"
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Захист від випадкового видалення"
  type        = bool
  default     = false
}

variable "max_connections" {
  description = "Параметр max_connections"
  type        = string
  default     = "100"
}

variable "log_statement" {
  description = "Параметр log_statement: none, ddl, mod або all"
  type        = string
  default     = "ddl"
}

variable "work_mem" {
  description = "Параметр work_mem у КБ"
  type        = string
  default     = "4096"
}

variable "tags" {
  description = "Додаткові теги для всіх ресурсів"
  type        = map(string)
  default     = {}
}
