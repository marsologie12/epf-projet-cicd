variable "project" {
  type        = string
  default     = "epf"
  description = "Préfixe des ressources"
}

variable "app_env" {
  type        = string
  default     = "staging"
  description = "Valeur de APP_ENV injectée dans les conteneurs web"
}

variable "app_image" {
  type        = string
  default     = ""
  description = "Image de l'application à déployer. Vide = construire l'image depuis app_context"
}

variable "app_context" {
  type        = string
  default     = "../.."
  description = "Chemin (relatif à ce dossier) du code de l'application contenant le Dockerfile. \"../..\" = racine du dépôt (kit placé dans infra/terraform/). Mettre \"../epf-app\" si le kit est utilisé en place dans starter/."
}

variable "web_count" {
  type        = number
  default     = 2
  description = "Nombre d'instances web derrière le load balancer"

  validation {
    condition     = var.web_count >= 1 && var.web_count <= 5
    error_message = "web_count doit être compris entre 1 et 5."
  }
}

variable "lb_port" {
  type        = number
  default     = 8080
  description = "Port publié sur la machine hôte pour le load balancer"
}

variable "db_name" {
  type    = string
  default = "app"
}

variable "db_user" {
  type    = string
  default = "app"
}
