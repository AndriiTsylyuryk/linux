# Фінальний проєкт DevOps: Django на AWS (EKS) з CI/CD та моніторингом

Весь стенд створює Terraform: мережа, кластер Kubernetes, база даних, реєстр образів, CI/CD та моніторинг.

```
git push -> Jenkins (Kaniko) -> ECR -> Jenkins оновлює tag у values.yaml (main) -> Argo CD -> Django (HPA) -> RDS
                                                                                     Prometheus -> Grafana
```

**Увага: EKS, NAT Gateway, вузли EC2, RDS і LoadBalancer платні щогодини (приблизно $8-10 на добу). Після перевірки виконайте `terraform destroy` (розділ «Видалення»).**

## Структура

| Шлях | Що робить |
|---|---|
| `main.tf`, `variables.tf`, `outputs.tf`, `backend.tf` | Підключення модулів, провайдери, виводи, стейт у S3 + DynamoDB |
| `modules/s3-backend` | S3-бакет (версіонування) і DynamoDB для блокування стейту |
| `modules/vpc` | VPC, 3 публічні та 3 приватні підмережі, Internet Gateway, NAT Gateway, таблиці маршрутів |
| `modules/ecr` | Репозиторій образів із скануванням при пуші |
| `modules/eks` | Кластер EKS, вузли, metrics-server, EBS CSI driver (`aws_ebs_csi_driver.tf`) |
| `modules/rds` | Універсальний модуль RDS / Aurora ([документація](modules/rds/README.md)) |
| `modules/jenkins` | Helm release Jenkins, Kaniko-агенти, роль для пушу в ECR |
| `modules/argo_cd` | Helm release Argo CD і локальний чарт `charts/` з Application та Repository |
| `modules/monitoring` | Helm releases Prometheus і Grafana (datasource та дашборди вже підключені) |
| `charts/django-app` | Helm-чарт Django: Deployment, Service, ConfigMap, Secret, HPA |
| `Django/` | Застосунок (`app/`), `Dockerfile`, `Jenkinsfile`, `docker-compose.yaml` для локального запуску |

Файл Helm release для Argo CD названо `argo_cd.tf`, бо в схемі завдання там помилково `jenkins.tf`.

## Безпека

- **VPC.** Вузли EKS і база даних лежать у приватних підмережах без публічних адрес. Назовні вузли ходять лише через NAT Gateway. У публічних підмережах тільки балансувальники та сам NAT.
- **Security Group бази даних** пускає тільки порт 5432 і тільки з CIDR VPC. `publicly_accessible = false`, диск шифрується.
- **IAM.** Ролі кластера і вузлів мають мінімальні managed-політики. Jenkins-агенти та EBS CSI отримують права через EKS Pod Identity: ключів AWS у кластері немає.
- **Секрети.** Пароль БД генерує Terraform (`random_password`), у Git його немає. Він передається Argo CD як параметр Helm. Токен GitHub задається змінною середовища, `*.tfvars` та стейт у `.gitignore`.

## Автомасштабування

HPA (`charts/django-app/templates/hpa.yaml`): від 2 до 6 подів Django при завантаженні CPU вище 70%. Метрики дає metrics-server, який ставить модуль `eks`.

## Що потрібно перед запуском

1. **GitHub personal access token** із правом запису в репозиторій: Jenkins пушить у нього тег образу, Argo CD читає з нього чарт.
2. **Права AWS** для користувача Terraform: EKS, EC2, IAM, ECR, RDS, S3, DynamoDB.
3. **Гілка `main`.** Jenkins пушить тег у `main`, а Argo CD стежить за `main`, тому злийте гілку `final-project` у `main`.
4. Встановлені `terraform`, `aws`, `kubectl`, `helm`.

## 1. Підготовка і розгортання

Бакета для стейту ще немає, тому перший `apply` йде з локальним стейтом, потім стейт переноситься в S3:

```bash
cd final-project
export TF_VAR_github_username=<ваш_логін>
export TF_VAR_github_token=<токен>

mv backend.tf backend.tf.off
terraform init
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state
```

Параметри, які можна змінити (`variables.tf`): `region`, `repo_url`, `app_branch`, `chart_branch`, `use_aurora` (`true` — Aurora замість RDS).

Після `apply` налаштуйте `kubectl`:

```bash
aws eks update-kubeconfig --region eu-north-1 --name final-project-eks
```

## 2. Перевірка стану

```bash
kubectl get all -n jenkins
kubectl get all -n argocd
kubectl get all -n monitoring
kubectl -n argocd get applications     # django-app: Synced, Healthy
kubectl -n django get pods,hpa,svc
```

## 3. Доступ до сервісів

```bash
# Jenkins: http://localhost:8080, користувач admin
kubectl port-forward svc/jenkins 8080:8080 -n jenkins
terraform output -raw jenkins_admin_password

# Argo CD: http://localhost:8081 (HTTP, бо server.insecure=true), користувач admin
kubectl port-forward svc/argocd-server 8081:443 -n argocd
terraform output -raw argocd_admin_password
```

## 4. Моніторинг

```bash
# Grafana: http://localhost:3000, користувач admin
kubectl port-forward svc/grafana 3000:80 -n monitoring
terraform output -raw grafana_admin_password
```

У Grafana вже є джерело даних Prometheus і два дашборди: **Node Exporter Full** (вузли) та **Kubernetes cluster monitoring** (поди та контейнери). Prometheus також можна відкрити через `kubectl port-forward svc/prometheus-server 9090:80 -n monitoring`.

Щоб побачити автомасштабування, подайте навантаження на Django і спостерігайте `kubectl -n django get hpa -w`: кількість подів зросте до 6, а на дашборді з'явиться зростання CPU.

## Як працює CI/CD

1. Jenkins має job `django-ci` (створює JCasC з `modules/jenkins/values.yaml`). Він опитує Git кожні 5 хвилин, а також запускається вручну.
2. Pipeline (`Django/Jenkinsfile`) піднімає под із Kaniko та git. Kaniko збирає `Django/Dockerfile` і пушить образ в ECR з тегом `<номер збірки>-<коміт>`, вхід в ECR відбувається через роль Pod Identity.
3. Pipeline міняє `image.tag` у `charts/django-app/values.yaml` і пушить у `main` із `[skip ci]`, щоб не запускати збірку повторно.
4. Argo CD (автосинхронізація з `prune` і `selfHeal`) бачить коміт і розгортає застосунок у namespace `django`. Django підключається до RDS, а адреса, імʼя БД, користувач і пароль приходять із Terraform.

До першої збірки в Jenkins под Django чекає на образ (`ImagePullBackOff`): запустіть `django-ci -> Build Now`.

## Локальний запуск Django

```bash
cd Django
docker compose -f docker-compose.yaml up --build   # http://localhost:8000
```

## Видалення

Балансувальники, створені сервісами Kubernetes, блокують видалення VPC, тому спочатку:

```bash
kubectl -n argocd delete application django-app
kubectl delete namespace django
```

Далі переносимо стейт назад на комп'ютер і знищуємо все (разом з S3-бакетом і DynamoDB, тому наступний запуск знову починається з локального стейту):

```bash
mv backend.tf backend.tf.off
terraform init -migrate-state
# очистити бакет стейту разом з усіма версіями (S3 Console -> Empty)
terraform destroy
mv backend.tf.off backend.tf
```
