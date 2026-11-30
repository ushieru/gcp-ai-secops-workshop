# SOLO PARA ANÁLISIS ESTÁTICO - NO EJECUTAR terraform apply
# ==============================================================================
# Laboratorio 01: Auditoría de Infraestructura como Código (IaC) en GCP
# ADVERTENCIA: Este archivo contiene vulnerabilidades críticas deliberadas
# con fines educativos. NO ejecutes `terraform init` ni `terraform apply`.
# ==============================================================================

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = "proj-finanzas-prod"
  region  = "us-central1"
  zone    = "us-central1-a"
}

resource "google_storage_bucket" "financial_exports_bucket" {
  name                        = "proj-finanzas-prod-customers-pii-backups"
  location                    = "US"
  force_destroy               = true
  uniform_bucket_level_access = false
}

resource "google_storage_bucket_iam_binding" "public_bucket_read" {
  bucket = google_storage_bucket.financial_exports_bucket.name
  role   = "roles/storage.objectViewer"

  members = [
    "allUsers",
  ]
}

resource "google_compute_firewall" "allow_admin_remote_access" {
  name        = "fw-allow-ssh-rdp-worldwide"
  network     = "default"
  description = "Permite acceso administrativo remoto directo a las instancias"
  direction   = "INGRESS"
  priority    = 1000

  source_ranges = ["0.0.0.0/0"]

  allow {
    protocol = "tcp"
    ports    = ["22", "3389"]
  }
}

resource "google_service_account" "app_backend_sa" {
  account_id   = "app-backend-sa"
  display_name = "Service Account para el Backend de Pagos"
}

resource "google_project_iam_member" "app_backend_sa_owner_binding" {
  project = "proj-finanzas-prod"
  role    = "roles/owner"
  member  = "serviceAccount:${google_service_account.app_backend_sa.email}"
}

resource "google_compute_instance" "payments_worker_vm" {
  name         = "payments-worker-prod-01"
  machine_type = "e2-standard-2"
  zone         = "us-central1-a"

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 50
    }
  }

  network_interface {
    network = "default"
    access_config {
      network_tier = "PREMIUM"
    }
  }

  metadata = {
    serial-port-enable = "TRUE"
    block-project-ssh-keys = "FALSE"
  }

  service_account {
    email  = google_service_account.app_backend_sa.email
    scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }
}

resource "google_sql_database_instance" "core_banking_db" {
  name             = "core-banking-postgres-prod"
  database_version = "POSTGRES_15"
  region           = "us-central1"
  deletion_protection = false

  settings {
    tier = "db-custom-2-7680"

    ip_configuration {
      ipv4_enabled = true
      require_ssl  = false

      authorized_networks {
        name  = "allow-all-internet"
        value = "0.0.0.0/0"
      }
    }

    backup_configuration {
      enabled = false
    }
  }
}
