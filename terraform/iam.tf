# ============================================================
# IAM Configuration
# File: terraform/iam.tf
# ============================================================

# ---------- Service Account ----------
resource "google_service_account" "vm_sa" {
  account_id   = "${var.prefix}-vm-sa"
  display_name = "VM Service Account"
  description  = "Service account used by GCP VM instances"
}

# Monitoring metric writer
resource "google_project_iam_member" "vm_metric_writer" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.vm_sa.email}"
}

# Log writer
resource "google_project_iam_member" "vm_log_writer" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.vm_sa.email}"
}

# Storage object viewer (for reading config buckets)
resource "google_project_iam_member" "vm_storage_viewer" {
  project = var.project_id
  role    = "roles/storage.objectViewer"
  member  = "serviceAccount:${google_service_account.vm_sa.email}"
}

# ---------- Developer Access ----------
resource "google_project_iam_member" "developer_access" {
  for_each = toset(var.developer_emails)
  project  = var.project_id
  role     = "roles/compute.instanceAdmin.v1"
  member   = "user:${each.value}"
}

# ---------- Viewer Access ----------
resource "google_project_iam_member" "viewer_access" {
  for_each = toset(var.viewer_emails)
  project  = var.project_id
  role     = "roles/compute.viewer"
  member   = "user:${each.value}"
}

# ---------- Custom VM Operator Role ----------
resource "google_project_iam_custom_role" "vm_operator" {
  role_id     = "vmOperator"
  title       = "VM Operator"
  description = "Custom role for operators who need to start/stop/reset VMs"
  permissions = [
    "compute.instances.start",
    "compute.instances.stop",
    "compute.instances.reset",
    "compute.instances.get",
    "compute.instances.list",
    "compute.zoneOperations.get"
  ]
}

# ---------- Audit Log Config ----------
resource "google_project_iam_audit_config" "audit" {
  project = var.project_id
  service = "allServices"

  audit_log_config {
    log_type = "ADMIN_READ"
  }
  audit_log_config {
    log_type = "DATA_READ"
  }
  audit_log_config {
    log_type = "DATA_WRITE"
  }
}
