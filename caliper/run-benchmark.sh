#!/bin/bash

################################################################################
# Hyperledger Caliper Benchmark Script
# Runs performance tests on MedTwin chaincode
################################################################################

set -e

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
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Running MedTwin Performance Benchmarks${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Change to script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Pre-flight checks
info "Running pre-flight checks..."

# Check if Fabric network is running
if ! docker ps | grep -q "peer0.hospital.com"; then
    error "Fabric network is not running!"
    echo "Please start the network first:"
    echo "  ./run.sh start"
fi

success "Fabric peers running"

# Check if chaincode is deployed
if ! docker exec cli peer lifecycle chaincode querycommitted \
    -C healthcare-channel 2>/dev/null | grep -q "medtwin"; then
    error "Chaincode is not deployed!"
    echo "Please deploy the chaincode first:"
    echo "  cd network && bash deploy-chaincode.sh"
fi

success "Chaincode deployed"

# Check if caliper is installed
if [ ! -d "node_modules" ]; then
    info "Caliper not installed, installing now..."
    npm install --quiet @hyperledger/caliper-cli@0.5.0
    npx caliper bind --caliper-bind-sut fabric:2.2 --caliper-bind-cwd ./ --caliper-bind-args="-g" 2>&1 | grep -v "npm notice" || true
    success "Caliper installed"
fi

echo ""
info "=========================================="
info "Benchmark Configuration"
info "=========================================="
info "Workers: 5"
info "Transactions: 100-1000 per round"
info "Test duration: ~5-10 minutes"
echo ""

read -p "Continue with benchmark? (y/n): " proceed
if [ "$proceed" != "y" ]; then
    info "Benchmark cancelled"
    exit 0
fi

echo ""
info "Starting benchmark..."
info "This will take several minutes..."
echo ""

# Run benchmark
npx caliper launch manager \
  --caliper-workspace ./ \
  --caliper-networkconfig networks/fabric-network.yaml \
  --caliper-benchconfig benchmarks/config.yaml \
  --caliper-flow-only-test \
  --caliper-fabric-gateway-enabled \
  --caliper-bind-sut fabric:2.2

BENCHMARK_EXIT_CODE=$?

echo ""

if [ $BENCHMARK_EXIT_CODE -eq 0 ]; then
    echo -e "${BLUE}========================================${NC}"
    success "Benchmark Completed Successfully!"
    echo -e "${BLUE}========================================${NC}"
    echo ""
    info "Results saved in: report.html"
    info "Open it in a browser to view detailed metrics"
    echo ""
    info "To view results:"
    echo "  • File: $(pwd)/report.html"
    echo "  • Use: python -m http.server 8000  # Then visit http://localhost:8000"
    echo ""
else
    error "Benchmark failed with exit code $BENCHMARK_EXIT_CODE"
fi

exit $BENCHMARK_EXIT_CODE
