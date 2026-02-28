# ============================================================
# VPC Firewall Rules
# File: terraform/firewall.tf
# ============================================================

# Allow HTTP from anywhere
resource "google_compute_firewall" "allow_http" {
  name    = "${var.prefix}-allow-http"
  network = google_compute_network.vpc.id
  description = "Allow HTTP traffic from the internet"
  priority = 1000
  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["http-server"]
}

# Allow HTTPS from anywhere
resource "google_compute_firewall" "allow_https" {
  name    = "${var.prefix}-allow-https"
  network = google_compute_network.vpc.id
  description = "Allow HTTPS traffic from the internet"
  priority = 1000
  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["443"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["https-server"]
}

# Restrict SSH to corporate IP only
resource "google_compute_firewall" "allow_ssh" {
  name    = "${var.prefix}-allow-ssh"
  network = google_compute_network.vpc.id
  description = "Allow SSH only from corporate IP range"
  priority = 900
  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = var.ssh_allowed_cidrs
}

# Allow GCP Load Balancer health check probes
resource "google_compute_firewall" "allow_health_check" {
  name    = "${var.prefix}-allow-health-check"
  network = google_compute_network.vpc.id
  description = "Allow GCP load balancer health checks"
  priority = 1000
  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["80"]
  }

  # Official GCP Load Balancer IP ranges
  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["http-server"]
}

# Allow internal VPC traffic
resource "google_compute_firewall" "allow_internal" {
  name    = "${var.prefix}-allow-internal"
  network = google_compute_network.vpc.id
  description = "Allow all internal VPC communication"
  priority = 1000
  direction = "INGRESS"

  allow {
    protocol = "tcp"
  }
  allow {
    protocol = "udp"
  }
  allow {
    protocol = "icmp"
  }

  source_ranges = ["10.0.0.0/8"]
}

# Explicitly deny RDP (Windows Remote Desktop)
resource "google_compute_firewall" "deny_rdp" {
  name    = "${var.prefix}-deny-rdp"
  network = google_compute_network.vpc.id
  description = "Explicitly deny RDP access from anywhere"
  priority = 500
  direction = "INGRESS"

  deny {
    protocol = "tcp"
    ports    = ["3389"]
  }

  source_ranges = ["0.0.0.0/0"]
}

# Deny all other ingress traffic (lowest priority catch-all)
resource "google_compute_firewall" "deny_all_ingress" {
  name    = "${var.prefix}-deny-all-ingress"
  network = google_compute_network.vpc.id
  description = "Deny all ingress not matched by higher priority rules"
  priority = 65534
  direction = "INGRESS"

  deny {
    protocol = "all"
  }

  source_ranges = ["0.0.0.0/0"]
}
