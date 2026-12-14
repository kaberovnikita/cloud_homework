#!/usr/bin/env bash

set -Eeuo pipefail

PREFIX="ipiris23"
NETWORK="${PREFIX}-network"
SUBNET="${PREFIX}-subnet"
VM="${PREFIX}-docker-engine"
DISK="${VM}-boot-disk"

ZONE="ru-central1-d"
CIDR="192.168.10.0/24"

PRIVATE_KEY="$HOME/.ssh/${VM}"
PUBLIC_KEY="${PRIVATE_KEY}.pub"

trap 'echo "Ошибка выполнения сценария, строка $LINENO" >&2' ERR

# Вывод справки
usage() {
    echo "Использование: $0 {create|delete}"
    echo "  create — создание ресурсов"
    echo "  delete — удаление ресурсов"
}

# Проверка количества аргументов
if [[ $# -ne 1 ]]; then
    usage
    exit 1
fi

# Проверка значения аргумента
if [[ "$1" != "create" && "$1" != "delete" ]]; then
    usage
    exit 1
fi

# Поиск ресурса по имени
resource_id() {
    local service="$1"
    local resource="$2"
    local name="$3"
    local result

    result=$(yc "$service" "$resource" list --format json) || return 1

    jq -r --arg name "$name" \
        '.[] | select(.name == $name) | .id' <<< "$result"
}

# Создание облачных ресурсов
create_resources() {

    # Проверка наличия SSH-ключей
    local missing=0

    for key in "$PRIVATE_KEY" "$PUBLIC_KEY"; do
        if [[ ! -f "$key" ]]; then
            echo "Ошибка: отсутствует файл $key" >&2
            missing=1
        fi
    done

    if [[ "$missing" -eq 1 ]]; then
        exit 1
    fi

    # Создание облачной сети
    local network_id
    network_id=$(resource_id vpc network "$NETWORK")

    if [[ -z "$network_id" ]]; then
        yc vpc network create --name "$NETWORK"
        echo "Сеть $NETWORK создана"
    else
        echo "Сеть $NETWORK уже существует"
    fi

    # Создание облачной подсети
    local subnet_id
    subnet_id=$(resource_id vpc subnet "$SUBNET")

    if [[ -z "$subnet_id" ]]; then
        yc vpc subnet create \
            --name "$SUBNET" \
            --network-name "$NETWORK" \
            --zone "$ZONE" \
            --range "$CIDR"

        echo "Подсеть $SUBNET создана"
    else
        echo "Подсеть $SUBNET уже существует"
    fi

    # Проверка наличия виртуальной машины
    local vm_id
    vm_id=$(resource_id compute instance "$VM")

    if [[ -z "$vm_id" ]]; then

        # Создание временного файла Docker Compose
        COMPOSE_FILE=$(mktemp)

        # Удаление временного файла при завершении сценария
        trap 'rm -f "$COMPOSE_FILE"' EXIT

        cat > "$COMPOSE_FILE" <<'YAML'
version: '3.8'

services:
  postgres:
    image: postgres:15
    restart: always
    environment:
      POSTGRES_USER: root
      POSTGRES_PASSWORD: root
      POSTGRES_DB: bookstore

  bookstore:
    image: jmix/jmix-bookstore
    restart: always
    depends_on:
      - postgres
    environment:
      MAIN_DATASOURCE_URL: jdbc:postgresql://postgres/bookstore
    ports:
      - "8080:8080"
YAML

        # Создание виртуальной машины
        yc compute instance create-with-container \
            --name "$VM" \
            --hostname "$VM" \
            --zone "$ZONE" \
            --platform standard-v3 \
            --cores 2 \
            --core-fraction 20 \
            --memory 8 \
            --preemptible \
            --create-boot-disk "name=$DISK,size=25,type=network-ssd" \
            --network-interface "subnet-name=$SUBNET,nat-ip-version=ipv4" \
            --ssh-key "$PUBLIC_KEY" \
            --docker-compose-file "$COMPOSE_FILE"

        echo "Виртуальная машина $VM создана"

    else
        echo "Виртуальная машина $VM уже существует"
    fi

    # Получение публичного IP-адреса
    local public_ip

    public_ip=$(yc compute instance get \
        --name "$VM" --format json | \
        jq -er '.network_interfaces[0].primary_v4_address.one_to_one_nat.address')

    # Вывод результатов
    echo
    echo "Создание ресурсов завершено"
    echo "SSH:"
    echo "ssh -i ~/.ssh/${VM} yc-user@${public_ip}"
    echo "URL приложения:"
    echo "http://${public_ip}:8080"
}

# Удаление отдельного ресурса
delete_resource() {
    local service="$1"
    local resource="$2"
    local name="$3"
    local id

    id=$(resource_id "$service" "$resource" "$name")

    if [[ -n "$id" ]]; then
        yc "$service" "$resource" delete --id "$id"
        echo "Ресурс $name удалён"
    else
        echo "Ресурс $name отсутствует"
    fi
}

# Удаление облачных ресурсов
delete_resources() {

    # Удаление в порядке, обратном созданию
    delete_resource compute instance "$VM"
    delete_resource compute disk "$DISK"
    delete_resource vpc subnet "$SUBNET"
    delete_resource vpc network "$NETWORK"

    echo "Удаление ресурсов завершено"
}

# Выбор режима работы
case "$1" in
    create)
        create_resources
        ;;
    delete)
        delete_resources
        ;;
esac