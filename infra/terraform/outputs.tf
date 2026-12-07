output "lb_url" {
  value       = "http://localhost:${var.lb_port}"
  description = "URL du load balancer"
}

output "web_instances" {
  value       = docker_container.web[*].name
  description = "Noms des instances web"
}

output "database_url" {
  value       = local.database_url
  sensitive   = true
  description = "Chaîne de connexion (contient le mot de passe généré) — visible via terraform output -raw database_url"
}
