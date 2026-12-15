# Lesson 5: інфраструктура AWS на Terraform

## Структура

| Шлях | Що робить |
|---|---|
| `main.tf` | Підключає модулі `s3-backend`, `vpc` та `ecr` |
| `backend.tf` | Зберігає стейт у S3, блокує його через DynamoDB |
| `outputs.tf` | Назви S3-бакета та таблиці DynamoDB, URL репозиторію ECR |
| `modules/s3-backend` | S3-бакет з версіонуванням і таблиця DynamoDB для стейтів |
| `modules/vpc` | VPC, 3 публічні та 3 приватні підмережі, Internet Gateway, NAT Gateway, дві таблиці маршрутів |
| `modules/ecr` | Репозиторій ECR зі скануванням образів при push і політикою доступу для акаунта |

## Мережа

- Публічні підмережі ведуть в інтернет через **Internet Gateway**.
- Приватні підмережі виходять в інтернет через **NAT Gateway** (з Elastic IP), який стоїть у першій публічній підмережі. Ззовні до них достукатися не можна.
- NAT один на всі зони, це дешевше, але він платний (приблизно $35 на місяць), поки існує.

## ECR

Репозиторій `lesson-5-ecr` сканує кожен образ після push (`scan_on_push = true`). Політика доступу дозволяє push і pull лише користувачам цього акаунта. URL виводиться як `ecr_repository_url`.

Регіон: `eu-north-1`. Ім'я S3-бакета в `main.tf` і `backend.tf` має бути унікальним у всьому AWS.

## Перший запуск

Бакета для стейту ще не існує, тому спочатку стейт локальний:

```bash
export AWS_REGION=eu-north-1
mv backend.tf backend.tf.off
terraform init
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state   # відповісти yes
```

## Звичайна робота

```bash
terraform init
terraform plan
terraform apply
```

## Видалення ресурсів

Бакет зі стейтом не можна видалити, поки стейт лежить у ньому:

1. `mv backend.tf backend.tf.off`
2. `terraform init -migrate-state`
3. Очистити бакет разом з усіма версіями об'єктів (S3 Console → Empty).
4. `terraform destroy`
5. `mv backend.tf.off backend.tf`
