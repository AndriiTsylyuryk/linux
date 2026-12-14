# Lesson 5: інфраструктура AWS на Terraform

## Структура

| Шлях | Що робить |
|---|---|
| `main.tf` | Підключає модулі `s3-backend` та `vpc` |
| `backend.tf` | Зберігає стейт у S3, блокує його через DynamoDB |
| `outputs.tf` | Назви S3-бакета та таблиці DynamoDB |
| `modules/s3-backend` | S3-бакет з версіонуванням і таблиця DynamoDB для стейтів |
| `modules/vpc` | VPC, 3 публічні та 3 приватні підмережі, Internet Gateway, публічна таблиця маршрутів |

NAT Gateway не створюється, тому приватні підмережі не мають виходу в інтернет.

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
