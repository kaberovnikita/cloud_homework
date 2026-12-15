data "yandex_compute_image" "coi" {
  family = "container-optimized-image"
}
resource "yandex_vpc_network" "network" {
  name = "${var.prefix}-network"
}
resource "yandex_vpc_subnet" "subnet" {
  name           = "${var.prefix}-subnet"
  zone           = var.zone
  network_id     = yandex_vpc_network.network.id
  v4_cidr_blocks = [var.subnet_cidr]
}
resource "yandex_compute_instance" "docker_engine" {
  name        = "${var.prefix}-docker-engine"
  hostname    = "${var.prefix}-docker-engine"
  zone        = var.zone
  platform_id = "standard-v3"
  resources {
    cores         = 2
    memory        = 8
    core_fraction = 20
  }
  scheduling_policy {
    preemptible = true
  }
  boot_disk {
    auto_delete = true
    initialize_params {
      name     = "${var.prefix}-docker-engine-boot-disk"
      image_id = data.yandex_compute_image.coi.id
      type     = "network-ssd"
      size     = 25
    }
  }
  network_interface {
    subnet_id = yandex_vpc_subnet.subnet.id
    nat       = true
  }
  metadata = {
    docker-compose = file("${path.module}/docker-compose.yaml")
    ssh-keys       = "yc-user:${trimspace(file(pathexpand("~/.ssh/${var.prefix}-docker-engine.pub")))}"
    enable-oslogin = "false"
  }
  lifecycle {
    ignore_changes = [boot_disk[0].initialize_params[0].image_id]
  }
}
