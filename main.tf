terraform {
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "2.27.0"
    }
  }
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}

variable "page_content" {
  type    = string
  default = "<h1>Version 2 - Nginx modifié via variable Terraform</h1>"
}

# ConfigMap: صفحة HTML
resource "kubernetes_config_map" "httpd_index" {
  metadata {
    name      = "httpd-index"
    namespace = "contact-walid-labidi-dev"
  }
  data = {
    "index.html" = var.page_content
  }
}

# Deployment: httpd (Apache) من OpenShift UBI
resource "kubernetes_deployment" "httpd" {
  metadata {
    name      = "httpd-app"
    namespace = "contact-walid-labidi-dev"
  }
  spec {
    replicas = 1
    selector {
      match_labels = {
        app = "httpd-app"
      }
    }
    template {
      metadata {
        labels = {
          app = "httpd-app"
        }
      }
      spec {
        container {
          name  = "httpd"
          image = "registry.access.redhat.com/ubi8/httpd-24" # صورة Apache مدعومة

          port {
            container_port = 8080
          }

          volume_mount {
            mount_path = "/var/www/html"
            name       = "html"
          }
        }

        volume {
          name = "html"
          config_map {
            name = kubernetes_config_map.httpd_index.metadata[0].name
          }
        }
      }
    }
  }
}

# Service داخلي
resource "kubernetes_service" "httpd" {
  metadata {
    name      = "httpd-service"
    namespace = "contact-walid-labidi-dev"
  }
  spec {
    selector = {
      app = "httpd-app"
    }
    port {
      port        = 8080
      target_port = 8080
    }
  }
}
