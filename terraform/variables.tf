# ============================================================
# Variables
# File: terraform/variables.tf
# ============================================================

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP Zone"
  type        = string
  default     = "us-central1-a"
}

variable "prefix" {
  description = "Prefix for all resource names"
  type        = string
  default     = "gcp-infra"
}

variable "machine_type" {
  description = "Machine type for VM instances"
  type        = string
  default     = "e2-medium"
}

variable "min_instances" {
  description = "Minimum number of VM instances"
  type        = number
  default     = 2
}

variable "max_instances" {
  description = "Maximum number of VM instances"
  type        = number
  default     = 10
}

variable "target_cpu_utilization" {
  description = "Target CPU utilization for autoscaling (0.0 - 1.0)"
  type        = number
  default     = 0.60
}

variable "ssh_allowed_cidrs" {
  description = "CIDR ranges allowed for SSH access"
  type        = list(string)
  default     = ["203.0.113.0/24"]
}

variable "developer_emails" {
  description = "List of developer email addresses for VM admin access"
  type        = list(string)
  default     = []
}

variable "viewer_emails" {
  description = "List of viewer email addresses for read-only access"
  type        = list(string)
  default     = []
}
