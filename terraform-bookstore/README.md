# Облачный сервер (Terraform) — ipiris23

Конфигурация восстановлена по ранее выполненному заданию. Terraform >= 1.5, провайдер yandex-cloud/yandex 0.194.0.

Перед запуском удалите ресурсы задания Bash-сценария. Используйте существующие SSH-ключи в ~/.ssh/ipiris23-docker-engine и .pub (раскрытый ранее ключ необходимо заменить вне Terraform).

В Cloud Shell используйте рабочую директорию /tmp/ipiris23-terraform на ext4. Храните актуальные копии конфигурации, terraform.tfstate и .terraform.lock.hcl в ~/terraform-bookstore. Не перезаписывайте новое состояние старым. Не удаляйте state и не публикуйте его.

Аутентификация:
```bash
export YC_TOKEN=$(yc iam create-token)
export YC_CLOUD_ID=$(yc config get cloud-id)
export YC_FOLDER_ID=$(yc config get folder-id)
terraform init
terraform validate
terraform apply
```

Файл .terraform.lock.hcl не включён в восстановленный архив: оригинал находится в ~/terraform-bookstore на Cloud Shell. Скопируйте его оттуда либо создайте настоящим terraform init и обязательно добавьте в Git. Не создавайте фиктивные контрольные суммы.

Повторите apply для проверки отсутствия изменений. После демонстрации выполните terraform destroy и повторите destroy. Скопируйте актуальный state в постоянную директорию после каждой операции изменения инфраструктуры.

Образ выбирается по семейству container-optimized-image; lifecycle.ignore_changes предотвращает изменение image_id существующей ВМ. Это не абсолютная фиксация ID для новых ВМ.
