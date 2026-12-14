# Lesson 7: Django у Kubernetes (EKS, ECR, Helm)

Terraform створює S3 та DynamoDB для стейту, VPC, репозиторій ECR і кластер EKS. Helm-чарт `charts/django-app` розгортає Django з теми 4.

**Увага: EKS, вузли EC2 та LoadBalancer платні щогодини. Після перевірки видаліть ресурси.**

Регіон: `eu-north-1`. Команди нижче виконуються з папки `lesson-7`.

## 1. Інфраструктура

Першого разу бакета для стейту ще немає, тому спочатку стейт локальний:

```bash
mv backend.tf backend.tf.off
terraform init
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state
```

## 2. Доступ через kubectl

```bash
aws eks update-kubeconfig --region eu-north-1 --name lesson-7-eks
kubectl get nodes
```

## 3. Образ в ECR

```bash
REPO=$(terraform output -raw ecr_repository_url)
aws ecr get-login-password --region eu-north-1 | docker login --username AWS --password-stdin "${REPO%/*}"
docker build --platform linux/amd64 -t "$REPO:latest" ..
docker push "$REPO:latest"
```

## 4. Helm

```bash
helm upgrade --install django-app charts/django-app \
  --set image.repository="$REPO" \
  --set secret.postgresPassword="$(openssl rand -hex 16)" \
  --set secret.djangoSecretKey="$(openssl rand -hex 32)"

kubectl get pods,hpa
kubectl get service django-app   # EXTERNAL-IP — адреса застосунку, відкрити /admin/
```

Повторний запуск тієї ж команди згенерує новий пароль, а БД пам'ятає старий. Для оновлення чарта:

```bash
helm upgrade django-app charts/django-app --reuse-values
```

## 5. Видалення

```bash
helm uninstall django-app        # спочатку: інакше LoadBalancer заблокує видалення VPC
mv backend.tf backend.tf.off
terraform init -migrate-state
# очистити бакет стейту з усіма версіями (S3 Console → Empty)
terraform destroy
mv backend.tf.off backend.tf
```
