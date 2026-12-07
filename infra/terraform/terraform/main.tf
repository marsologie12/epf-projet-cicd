# Infrastructure "simulée" avec le provider Docker :
#   - un réseau privé (≈ VPC)
#   - une base de données PostgreSQL (≈ RDS)
#   - N serveurs web exécutant l'application (≈ EC2 / conteneurs managés)
#   - un load balancer Nginx exposé sur l'hôte (≈ ALB)

# ---------- Réseau ----------
resource "docker_network" "app" {
  name = "${var.project}-net"
}

# ---------- Base de données ----------
resource "random_password" "db" {
  length  = 20
  special = false
}

resource "docker_image" "postgres" {
  name = "postgres:16-alpine"
}

# resource "docker_container" "db" {
#   name  = "${var.project}-db"
#   image = docker_image.postgres.image_id
#
#   env = [
#     "POSTGRES_DB=${var.db_name}",
#     "POSTGRES_USER=${var.db_user}",
#     "POSTGRES_PASSWORD=${random_password.db.result}",
#   ]
#
#   networks_advanced {
#     name = docker_network.app.name
#   }
#
#   healthcheck {
#     test     = ["CMD-SHELL", "pg_isready -U ${var.db_user} -d ${var.db_name}"]
#     interval = "5s"
#     timeout  = "3s"
#     retries  = 5
#   }
#
#   # Décommenter pour protéger la base contre une destruction accidentelle (étape 5 du TP)
#   # lifecycle {
#   #   prevent_destroy = true
#   # }
# }

locals {
  # Remplacé temporairement (au lieu de docker_container.db.name) tant que la DB est commentée
  database_url = "postgres://${var.db_user}:${random_password.db.result}@${var.project}-db:5432/${var.db_name}"
  web_names    = [for i in range(var.web_count) : "${var.project}-web-${i + 1}"]
}

# ---------- Application ----------
# Si app_image est vide, l'image est construite depuis var.app_context (par défaut la racine du dépôt) ; sinon on utilise l'image indiquée (ex. ghcr.io/org/app:1.2.0).
resource "docker_image" "app" {
  name = var.app_image != "" ? var.app_image : "${var.project}-app:tf"

  dynamic "build" {
    for_each = var.app_image == "" ? [1] : []
    content {
      context = abspath("${path.module}/${var.app_context}")
      tag     = ["${var.project}-app:tf"]
      build_args = {
        APP_VERSION = "tf-local"
      }
    }
  }

  keep_locally = true
}

resource "docker_container" "web" {
  count = var.web_count

  name  = local.web_names[count.index]
  image = docker_image.app.image_id

  env = [
    "APP_ENV=${var.app_env}",
    "DATABASE_URL=${local.database_url}",
    "PORT=3000",
  ]

  networks_advanced {
    name = docker_network.app.name
  }

  healthcheck {
    test     = ["CMD-SHELL", "wget -qO- http://localhost:3000/health || exit 1"]
    interval = "5s"
    timeout  = "3s"
    retries  = 3
  }

  # depends_on = [docker_container.db]
}

# ---------- Load balancer ----------
resource "docker_image" "nginx" {
  name = "nginx:1.27-alpine"
}

resource "docker_container" "lb" {
  name  = "${var.project}-lb"
  image = docker_image.nginx.image_id

  ports {
    internal = 80
    external = var.lb_port
  }

  networks_advanced {
    name = docker_network.app.name
  }

  upload {
    file = "/etc/nginx/nginx.conf"
    content = templatefile("${path.module}/templates/nginx.conf.tftpl", {
      upstreams = local.web_names
    })
  }

  depends_on = [docker_container.web]
}
