#!/bin/bash
# ============================================================
# deploy.sh — One-click GCP Infrastructure Deployment
# Usage: ./scripts/deploy.sh <project-id>
# ============================================================

set -euo pipefail

PROJECT_ID="${1:-}"
REGION="us-central1"
ZONE="us-central1-a"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

log() { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[OK]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

[ -z "$PROJECT_ID" ] && error "Usage: $0 <project-id>"

log "Starting GCP Infrastructure Deployment"
log "Project: $PROJECT_ID | Region: $REGION | Zone: $ZONE"

# ---- Authenticate & Configure ----
log "Configuring gcloud..."
gcloud config set project "$PROJECT_ID"
gcloud config set compute/region "$REGION"
gcloud config set compute/zone "$ZONE"

# ---- Enable APIs ----
log "Enabling required GCP APIs..."
gcloud services enable compute.googleapis.com iam.googleapis.com \
  cloudmonitoring.googleapis.com logging.googleapis.com \
  cloudresourcemanager.googleapis.com
success "APIs enabled"

# ---- Deploy with Terraform ----
log "Initializing Terraform..."
cd "$(dirname "$0")/../terraform"
terraform init

log "Validating configuration..."
terraform validate

log "Generating deployment plan..."
terraform plan -var="project_id=$PROJECT_ID" -out=tfplan

echo ""
warn "Review the plan above. Proceed with deployment? (yes/no)"
read -r CONFIRM
[ "$CONFIRM" != "yes" ] && { warn "Deployment cancelled."; exit 0; }

log "Applying Terraform configuration..."
terraform apply tfplan

# ---- Verify Deployment ----
LB_IP=$(terraform output -raw load_balancer_ip)
MIG_NAME=$(terraform output -raw mig_name)
SA_EMAIL=$(terraform output -raw service_account_email)

success "Deployment complete!"
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Deployment Summary${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "  Load Balancer IP : ${BLUE}$LB_IP${NC}"
echo -e "  MIG Name         : ${BLUE}$MIG_NAME${NC}"
echo -e "  Service Account  : ${BLUE}$SA_EMAIL${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
log "Waiting for load balancer to become ready (this may take 2-3 minutes)..."
sleep 30
curl -s "http://$LB_IP/health" && success "Health check passed!" || warn "Health check not ready yet — try again in 2 minutes"
