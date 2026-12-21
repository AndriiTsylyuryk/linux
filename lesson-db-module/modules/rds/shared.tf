resource "random_password" "this" {
  count   = var.password == null ? 1 : 0
  length  = 24
  special = false
}

locals {
  engine         = coalesce(var.engine, var.use_aurora ? "aurora-postgresql" : "postgres")
  engine_version = coalesce(var.engine_version, var.use_aurora ? "16" : "17")
  instance_class = coalesce(var.instance_class, var.use_aurora ? "db.t3.medium" : "db.t3.micro")
  password       = coalesce(var.password, try(random_password.this[0].result, null))
  # postgres + 17.5 -> postgres17, aurora-postgresql + 16.4 -> aurora-postgresql16
  parameter_group_family = "${local.engine}${split(".", local.engine_version)[0]}"
  tags                   = merge({ Name = var.name }, var.tags)
}

resource "aws_db_subnet_group" "this" {
  name       = var.name
  subnet_ids = var.subnet_ids
  tags       = local.tags
}

resource "aws_security_group" "this" {
  name        = "${var.name}-db"
  description = "Access to ${var.name} database"
  vpc_id      = var.vpc_id
  tags        = local.tags
}

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = toset(var.allowed_cidr_blocks)

  security_group_id = aws_security_group.this.id
  cidr_ipv4         = each.value
  from_port         = 5432
  to_port           = 5432
  ip_protocol       = "tcp"
}

# Параметри рівня інстанса: ця група підходить і для RDS, і для інстансів Aurora
resource "aws_db_parameter_group" "this" {
  name   = var.name
  family = local.parameter_group_family
  tags   = local.tags

  # pending-reboot працює і для статичних параметрів (max_connections), і для динамічних
  parameter {
    name         = "max_connections"
    value        = var.max_connections
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "log_statement"
    value        = var.log_statement
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "work_mem"
    value        = var.work_mem
    apply_method = "pending-reboot"
  }
}
