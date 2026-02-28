# ============================================================
# GCP VM Auto-Scaling Infrastructure — Terraform Configuration
# File: terraform/main.tf
# ============================================================

terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.5"
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

# ---------- VPC Network ----------
resource "google_compute_network" "vpc" {
  name                    = "${var.prefix}-vpc"
  auto_create_subnetworks = false
  description             = "Custom VPC for VM infrastructure"
}

resource "google_compute_subnetwork" "subnet" {
  name          = "${var.prefix}-subnet"
  ip_cidr_range = "10.0.0.0/24"
  region        = var.region
  network       = google_compute_network.vpc.id

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }
}

# ---------- Instance Template ----------
resource "google_compute_instance_template" "vm_template" {
  name_prefix  = "${var.prefix}-template-"
  machine_type = var.machine_type
  region       = var.region
  tags         = ["http-server", "https-server"]

  disk {
    source_image = "ubuntu-os-cloud/ubuntu-2204-lts"
    auto_delete  = true
    boot         = true
    disk_size_gb = 50
    disk_type    = "pd-ssd"
  }

  network_interface {
    network    = google_compute_network.vpc.id
    subnetwork = google_compute_subnetwork.subnet.id
    access_config {}  # Assigns ephemeral public IP
  }

  service_account {
    email  = google_service_account.vm_sa.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    startup-script = file("${path.module}/../scripts/startup.sh")
  }

  lifecycle {
    create_before_destroy = true
  }
}

# ---------- Health Check ----------
resource "google_compute_health_check" "vm_health" {
  name                = "${var.prefix}-health-check"
  check_interval_sec  = 10
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3

  http_health_check {
    port         = 80
    request_path = "/health"
  }
}

# ---------- Managed Instance Group ----------
resource "google_compute_instance_group_manager" "mig" {
  name               = "${var.prefix}-mig"
  base_instance_name = "${var.prefix}-instance"
  zone               = var.zone
  target_size        = var.min_instances

  version {
    instance_template = google_compute_instance_template.vm_template.id
  }

  named_port {
    name = "http"
    port = 80
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.vm_health.id
    initial_delay_sec = 120
  }
}

# ---------- Autoscaler ----------
resource "google_compute_autoscaler" "autoscaler" {
  name   = "${var.prefix}-autoscaler"
  zone   = var.zone
  target = google_compute_instance_group_manager.mig.id

  autoscaling_policy {
    min_replicas    = var.min_instances
    max_replicas    = var.max_instances
    cooldown_period = 60

    cpu_utilization {
      target = var.target_cpu_utilization
    }

    scale_in_control {
      max_scaled_in_replicas {
        fixed = 1
      }
      time_window_sec = 300
    }
  }
}

# ---------- Load Balancer ----------
resource "google_compute_global_address" "lb_ip" {
  name = "${var.prefix}-lb-ip"
}

resource "google_compute_backend_service" "backend" {
  name                  = "${var.prefix}-backend"
  protocol              = "HTTP"
  port_name             = "http"
  load_balancing_scheme = "EXTERNAL"
  timeout_sec           = 30

  backend {
    group           = google_compute_instance_group_manager.mig.instance_group
    balancing_mode  = "UTILIZATION"
    capacity_scaler = 1.0
  }

  health_checks = [google_compute_health_check.vm_health.id]
}

resource "google_compute_url_map" "url_map" {
  name            = "${var.prefix}-url-map"
  default_service = google_compute_backend_service.backend.id
}

resource "google_compute_target_http_proxy" "http_proxy" {
  name    = "${var.prefix}-http-proxy"
  url_map = google_compute_url_map.url_map.id
}

resource "google_compute_global_forwarding_rule" "forwarding_rule" {
  name                  = "${var.prefix}-forwarding-rule"
  ip_protocol           = "TCP"
  load_balancing_scheme = "EXTERNAL"
  port_range            = "80"
  target                = google_compute_target_http_proxy.http_proxy.id
  ip_address            = google_compute_global_address.lb_ip.address
}

# ---------- Outputs ----------
output "load_balancer_ip" {
  value       = google_compute_global_address.lb_ip.address
  description = "Public IP address of the load balancer"
}

output "mig_name" {
  value       = google_compute_instance_group_manager.mig.name
  description = "Name of the Managed Instance Group"
}

output "service_account_email" {
  value       = google_service_account.vm_sa.email
  description = "Service account email used by VM instances"
}
