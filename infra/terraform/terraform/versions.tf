terraform {
  required_version = ">= 1.6"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "docker" {
  # Docker Desktop (Windows/macOS) et Linux : le socket par défaut convient.
  # Sous Windows sans WSL, remplacer par : host = "npipe:////.//pipe//docker_engine"
}
