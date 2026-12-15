output "ssh_command" {
  description = "Команда подключения по SSH"
  value = "ssh -i ~/.ssh/${var.prefix}-docker-engine yc-user@${yandex_compute_instance.docker_engine.network_interface[0].nat_ip_address}"
}
output "application_url" {
  description = "URL приложения Jmix Bookstore"
  value = "http://${yandex_compute_instance.docker_engine.network_interface[0].nat_ip_address}:8080"
}
