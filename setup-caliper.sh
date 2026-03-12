#!/bin/bash

################################################################################
# Hyperledger Caliper Setup Script
# Installs and configures Caliper for performance benchmarking
################################################################################

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

success() {
    echo -e "${GREEN}✅ $1${NC}"
}

error() {
    echo -e "${RED}❌ $1${NC}"
    exit 1
}

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Hyperledger Caliper Setup for MedTwin${NC}"
echo -e "${BLUE}========================================${NC}"

cd "$(dirname "${BASH_SOURCE[0]}")"

# Check if npm is installed
if ! command -v npm &> /dev/null; then
    error "npm is not installed"
fi

cd caliper

# Step 1: Check if dependencies exist
if [ -d "node_modules" ]; then
    info "Caliper already installed"
    success "Setup complete"
    exit 0
fi

# Step 2: Install Caliper CLI
info "Installing Caliper CLI..."
npm install --quiet @hyperledger/caliper-cli@0.5.0

# Step 3: Bind Caliper to Fabric 2.2 (compatible with 2.5)
info "Binding Caliper to Fabric 2.2..."
npx caliper bind --caliper-bind-sut fabric:2.2 --caliper-bind-cwd ./ --caliper-bind-args="-g" 2>&1 | grep -v "npm notice" || true

echo ""
echo -e "${BLUE}========================================${NC}"
success "Caliper installed successfully!"
echo -e "${BLUE}========================================${NC}"
echo ""
info "Next steps:"
echo "1. Run benchmarks: cd ../caliper && bash run-benchmark.sh"
echo "2. View results: open report.html in a browser"
echo ""