# Модуль rds

Один модуль для двох варіантів бази даних PostgreSQL:

| `use_aurora` | Що створюється |
|---|---|
| `false` (за замовчуванням) | одна `aws_db_instance` |
| `true` | `aws_rds_cluster` + writer `aws_rds_cluster_instance` (і reader, якщо `multi_az = true`) |

В обох випадках додатково створюються:

- `aws_db_subnet_group` з переданих підмереж;
- `aws_security_group` з правилами на порт 5432 для `allowed_cidr_blocks`;
- `aws_db_parameter_group` з `max_connections`, `log_statement`, `work_mem`; сімейство (`postgres17`, `aurora-postgresql16`) вираховується з `engine` і мажорної версії;
- пароль, якщо ви його не задали (`random_password`).

Файли: `shared.tf` (спільні ресурси), `rds.tf` (звичайна RDS), `aurora.tf` (Aurora), `variables.tf`, `outputs.tf`.

## Приклад використання

Мінімум: назва, VPC і підмережі.

```hcl
module "rds" {
  source = "./modules/rds"

  name                = "lesson-db"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnets
  allowed_cidr_blocks = ["10.0.0.0/16"]
}
```

Aurora з reader-інстансом і своїми параметрами:

```hcl
module "rds" {
  source = "./modules/rds"

  name                = "lesson-db"
  use_aurora          = true
  multi_az            = true
  instance_class      = "db.r6g.large"
  engine_version      = "16.4"
  max_connections     = "500"
  log_statement       = "all"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnets
  allowed_cidr_blocks = ["10.0.0.0/16"]
}
```

## Змінні

| Змінна | Тип | За замовчуванням | Опис |
|---|---|---|---|
| `name` | string | обов'язкова | Назва БД, з неї складаються імена всіх ресурсів |
| `use_aurora` | bool | `false` | `true` — Aurora, `false` — звичайна RDS |
| `engine` | string | `null` | `postgres` або `aurora-postgresql`; `null` — за `use_aurora` |
| `engine_version` | string | `null` | Версія, можна лише мажорна; `null` — `17` для RDS, `16` для Aurora |
| `instance_class` | string | `null` | Клас інстанса; `null` — `db.t3.micro` для RDS, `db.t3.medium` для Aurora |
| `multi_az` | bool | `false` | RDS: standby в іншій зоні. Aurora: додатковий reader |
| `allocated_storage` | number | `20` | Диск у ГБ (лише RDS, Aurora росте сама) |
| `db_name` | string | `appdb` | Назва БД, що створюється одразу |
| `username` | string | `dbadmin` | Майстер-користувач (`admin` у PostgreSQL зарезервовано) |
| `password` | string, sensitive | `null` | Пароль; `null` — модуль генерує випадковий |
| `vpc_id` | string | обов'язкова | VPC для Security Group |
| `subnet_ids` | list(string) | обов'язкова | Підмережі для DB Subnet Group (мінімум 2 зони) |
| `allowed_cidr_blocks` | list(string) | `[]` | Звідки дозволено підключення на 5432 |
| `publicly_accessible` | bool | `false` | Публічна адреса БД |
| `backup_retention_period` | number | `1` | Днів зберігання бекапів |
| `skip_final_snapshot` | bool | `true` | Пропустити фінальний снапшот при видаленні (у проді — `false`) |
| `deletion_protection` | bool | `false` | Захист від видалення |
| `max_connections` | string | `100` | Параметр `max_connections` |
| `log_statement` | string | `ddl` | `none`, `ddl`, `mod` або `all` |
| `work_mem` | string | `4096` | Параметр `work_mem` у КБ |
| `tags` | map(string) | `{}` | Додаткові теги |

## Виводи

`endpoint` (адреса для запису), `reader_endpoint` (лише Aurora, інакше `null`), `port`, `db_name`, `username`, `password` (sensitive), `security_group_id`, `subnet_group_name`, `parameter_group_name`.

## Як змінити тип БД, engine, клас інстанса

- **RDS <-> Aurora:** змініть `use_aurora`. Це інша ресурсна модель, тому Terraform видалить одну БД і створить іншу; дані треба перенести окремо (dump або снапшот).
- **Версія:** `engine_version = "16.4"`. Параметр-група перераховується сама (`postgres16`, `aurora-postgresql16`). Мажорне оновлення створює нову групу, тому змініть також `name`, якщо стара ще використовується.
- **Клас інстанса:** `instance_class = "db.t3.small"` для RDS, `db.r6g.large` для Aurora (Aurora не підтримує `db.t3.micro`).
- **Висока доступність:** `multi_az = true`.
- **Параметри:** `max_connections`, `log_statement`, `work_mem`. Вони застосовуються після перезавантаження інстанса (`pending-reboot`).
- **Рушій:** підтримується лише PostgreSQL, бо параметри `log_statement` та `work_mem` існують лише в ньому. Для MySQL треба змінити набір параметрів у `shared.tf` та порт у правилі Security Group.

## Обмеження

Версії за замовчуванням (`17`, `16`) і наявність класів інстансів у регіоні перевіряє AWS під час `apply`, `plan` цього не робить.
