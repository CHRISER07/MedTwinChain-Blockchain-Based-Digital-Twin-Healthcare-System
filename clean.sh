#!/bin/bash

################################################################################
# MedTwin System Cleanup Script
# Removes all containers, volumes, and networks
# USE WITH CAUTION - This will delete all data
################################################################################

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

success() {
    echo -e "${GREEN}✅ $1${NC}"
}

warn() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

error() {
    echo -e "${RED}❌ $1${NC}"
    exit 1
}

echo ""
echo -e "${RED}========================================${NC}"
warn "MedTwin System Cleanup"
echo -e "${RED}========================================${NC}"
echo ""
warn "This will DELETE all containers, volumes, and networks!"
warn "All data will be permanently lost!"
echo ""

read -p "Are you sure? Type 'yes' to continue: " confirm

if [ "$confirm" != "yes" ]; then
    info "Cleanup cancelled"
    exit 0
fi

echo ""
info "Starting cleanup..."
echo ""

# Kill any running node processes
info "Stopping backend services..."
pkill -f "node server.js" 2>/dev/null || true
pkill -f "npm start" 2>/dev/null || true
sleep 2
success "Backend services stopped"

# Stop Docker containers
info "Stopping Docker containers..."
cd "$(dirname "${BASH_SOURCE[0]}")/network"
docker-compose down -v 2>/dev/null || true
success "Containers stopped and volumes removed"

# Clean up chaincode containers and images
info "Cleaning up chaincode containers and images..."
docker ps -a | grep medtwin | awk '{print $1}' | xargs docker rm -f 2>/dev/null || true
docker images | grep medtwin | awk '{print $3}' | xargs docker rmi -f 2>/dev/null || true
success "Chaincode containers and images cleaned"

# Optional: remove leftover chaincode source artifacts that can bloat
# the workspace (tarballs, config blocks, stray folders).
read -p "Delete local chaincode build artifacts (tar.gz, config_block.pb)? (y/n): " delete_artifacts
if [ "$delete_artifacts" = "y" ]; then
    info "Removing chaincode artifacts from source directory..."
    rm -rf "$(dirname "${BASH_SOURCE[0]}")/chaincode/healthcare"/*.tar.gz \
          "$(dirname "${BASH_SOURCE[0]}")/chaincode/healthcare"/config_block.pb \
          "$(dirname "${BASH_SOURCE[0]}")/chaincode/healthcare"/chaincode 2>/dev/null || true
    success "Artifacts cleaned"
fi

# Optional: Clean up networks and volumes
echo ""
info "Additional cleanup options:"
echo ""

read -p "Remove all Docker volumes? (y/n): " remove_volumes
if [ "$remove_volumes" = "y" ]; then
    info "Removing Docker volumes..."
    docker volume prune -f > /dev/null
    success "Volumes removed"
fi

read -p "Remove network namespace? (y/n): " remove_networks
if [ "$remove_networks" = "y" ]; then
    info "Removing Docker networks..."
    docker network prune -f > /dev/null
    success "Networks removed"
fi

echo ""
echo -e "${BLUE}========================================${NC}"
success "Cleanup Complete!"
echo -e "${BLUE}========================================${NC}"
echo ""
info "To start fresh, run:"
echo "  ./run.sh start"
echo ""
