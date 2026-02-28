# ============================================================
#  terraform.tfvars — Pre-filled Configuration
#  Project: My Project 86288
#  Generated for: GCP VM Auto-Scaling Infrastructure
# ============================================================

# ✅ Your GCP Project ID
project_id = "reflected-codex-485716-g3"

# ✅ Region & Zone (Mumbai, India)
region = "asia-south1"
zone   = "asia-south1-a"

# ✅ Resource naming prefix
prefix = "gcp-infra"

# ✅ VM machine type (cost-effective for small workloads)
machine_type = "e2-medium"

# ✅ Auto-scaling: Min 1 / Max 3 (small, low cost)
min_instances = 1
max_instances = 3

# ✅ Target CPU before scaling up (60% is the sweet spot)
target_cpu_utilization = 0.60

# ✅ Your Google account email
developer_emails = ["maneyogesh065@gmail.com"]

# ✅ No viewers needed by default
viewer_emails = []

# ✅ Your IP — only you can SSH in
ssh_allowed_cidrs = ["103.134.164.220/32"]