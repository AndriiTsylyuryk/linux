# Lesson DB module: універсальний модуль RDS / Aurora

Нове в цьому завданні: `modules/rds`. Один модуль, який залежно від `use_aurora` створює Aurora-кластер або звичайну RDS-інстанцію, разом з DB Subnet Group, Security Group та Parameter Group. Повна документація: [modules/rds/README.md](modules/rds/README.md).

У кореневому `main.tf` модуль підключено до приватних підмереж VPC, режим перемикається змінною:

```bash
terraform apply -var use_aurora=false   # RDS PostgreSQL (за замовчуванням)
terraform apply -var use_aurora=true    # Aurora PostgreSQL
terraform output rds_endpoint
terraform output -raw rds_password
```

Решта проєкту (S3 backend, VPC, ECR, EKS, Jenkins, Argo CD, Helm-чарт) успадкована з попереднього завдання, нижче її опис без змін.

**RDS і Aurora теж платні (db.t3.micro та db.t3.medium); після перевірки зробіть `terraform destroy`.**

---

# CI/CD з Jenkins, Helm, Terraform та Argo CD (з lesson-8-9)

```
git push -> Jenkins (Kaniko збирає образ) -> ECR -> Jenkins оновлює tag у values.yaml (main) -> Argo CD синхронізує кластер
```

Terraform створює все: S3 і DynamoDB для стейту, VPC, ECR, кластер EKS з драйвером EBS CSI, а в кластері через Helm ставить **Jenkins** та **Argo CD**.

**Увага: EKS, вузли EC2 та три LoadBalancer платні щогодини (приблизно $6 на добу). Після перевірки видаліть ресурси.**

## Структура

| Шлях | Що робить |
|---|---|
| `main.tf`, `variables.tf`, `outputs.tf` | Підключення модулів, провайдери, виводи |
| `backend.tf` | Стейт у S3, блокування в DynamoDB |
| `modules/s3-backend`, `modules/vpc`, `modules/ecr` | Як у попередніх завданнях |
| `modules/rds` | Універсальний модуль RDS / Aurora |
| `modules/eks` | Кластер, вузли, metrics-server, `aws_ebs_csi_driver.tf` (диски EBS для Jenkins) |
| `modules/jenkins` | Helm release Jenkins, Kaniko-агенти, роль для пушу в ECR |
| `modules/argo_cd` | Helm release Argo CD та локальний чарт `charts/` з Application і Repository |
| `charts/django-app` | Helm-чарт Django (Deployment, Service, ConfigMap, Secret, HPA, PostgreSQL) |
| `Jenkinsfile` | Pipeline: Kaniko -> ECR -> оновлення тега в Git |

Файл Helm release для Argo CD названо `argo_cd.tf`, бо в схемі завдання там помилково `jenkins.tf`.

## Що потрібно перед запуском

1. **GitHub personal access token** з правом запису в репозиторій. Jenkins пушить у нього тег, Argo CD читає з нього чарт.
2. **Права AWS** для користувача, яким запускається Terraform: EKS, EC2, IAM, ECR, S3, DynamoDB.
3. **Чарт у гілці `main`.** Jenkins пушить тег у `main`, а Argo CD стежить за `main`, тому злийте `lesson-db-module` у `main`.
4. Встановлені `terraform`, `aws`, `kubectl`.

## Запуск

Бакета для стейту ще немає, тому перший `apply` з локальним стейтом:

```bash
cd lesson-db-module
export TF_VAR_github_username=<ваш_логін>
export TF_VAR_github_token=<токен>

mv backend.tf backend.tf.off
terraform init
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state
```

Доступ до кластера та адреси сервісів:

```bash
aws eks update-kubeconfig --region eu-north-1 --name lesson-db-module-eks
terraform output jenkins_url
terraform output -raw jenkins_admin_password
terraform output argocd_url
terraform output -raw argocd_admin_password
```

(Якщо адреса показує «ще створюється», зачекайте хвилину й повторіть `terraform refresh`.)

## Як це працює

1. У Jenkins є job `django-ci`, його створює JCasC з `modules/jenkins/values.yaml`. Він опитує Git кожні 5 хвилин і запускається вручну.
2. Pipeline піднімає под з двома контейнерами: **Kaniko** (збірка без Docker) та **git**.
3. Kaniko збирає образ із `Dockerfile` і пушить у ECR з тегом `<номер збірки>-<коміт>`. Вхід в ECR відбувається через роль EKS Pod Identity, ключів у кластері немає.
4. Pipeline клонує репозиторій, міняє `image.tag` у `charts/django-app/values.yaml` і пушить у `main`. Коміт має `[skip ci]`, тому нову збірку не запускає.
5. Argo CD (Application `django-app`, автосинхронізація з `prune` і `selfHeal`) бачить новий коміт і розгортає застосунок у namespace `django`.

Адреса репозиторію ECR і паролі БД та Django передаються в Argo CD як параметри Helm від Terraform, у Git їх немає.

## Перевірка

```bash
kubectl -n argocd get applications     # django-app: Synced, Healthy
kubectl -n django get pods,hpa,svc
```

Запустіть збірку в Jenkins (django-ci -> Build Now) і дивіться, як у Argo CD з'являється новий тег.

## Видалення

Балансувальники, які створили Argo CD і Jenkins, блокують видалення VPC, тому спочатку:

```bash
kubectl -n argocd delete application django-app
kubectl delete namespace django
```

Потім переносимо стейт назад на комп'ютер і знищуємо все:

```bash
mv backend.tf backend.tf.off
terraform init -migrate-state
# очистити бакет стейту з усіма версіями (S3 Console -> Empty)
terraform destroy
mv backend.tf.off backend.tf
```
