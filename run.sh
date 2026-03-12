#!/bin/bash

################################################################################
# MedTwin Complete Startup Script
# Run everything needed to get the system up and running
# 
# Usage: ./run.sh [option]
#   start       - Start the complete system (default)
#   stop        - Stop the system
#   logs        - View Docker logs
#   status      - Check system status
################################################################################

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Configuration
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NETWORK_DIR="$PROJECT_ROOT/network"
BACKEND_DIR="$PROJECT_ROOT/backend"
CALIPER_DIR="$PROJECT_ROOT/caliper"

# Logging functions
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
}

# Helper function to check if Docker is running
check_docker() {
    if ! command -v docker &> /dev/null; then
        error "Docker is not installed"
        exit 1
    fi
    
    if ! docker ps &> /dev/null; then
        error "Docker daemon is not running"
        exit 1
    fi
    
    success "Docker is running"
}

# Helper function to wait for service on a given host/port. Tries
# either "nc" if installed, or falls back to bash's /dev/tcp mechanism.
# $1 = host (default localhost)
# $2 = port
wait_for_port() {
    local host=${1:-localhost}
    local port=$2
    local max_attempts=30
    local attempt=0

    while [ $attempt -lt $max_attempts ]; do
        if command -v nc &>/dev/null; then
            nc -z "$host" "$port" 2>/dev/null && return 0
        else
            # try bash builtin TCP
            (echo > "/dev/tcp/$host/$port") &>/dev/null && return 0
        fi
        attempt=$((attempt + 1))
        sleep 1
    done

    return 1
}

# Start Fabric Network
start_network() {
    info "=========================================="
    info "Starting Hyperledger Fabric Network"
    info "=========================================="
    
    cd "$NETWORK_DIR"
    
    # Check if containers are already running
    if docker ps | grep -q "peer0.hospital.com"; then
        warn "Network containers already running"
        return 0
    fi
    
    info "Starting Docker containers..."
    docker-compose up -d
    
    # Wait for containers to be ready
    info "Waiting for network to be ready..."
    sleep 5
    
    if docker ps | grep -q "peer0.hospital.com"; then
        success "Fabric network started successfully"
        return 0
    else
        error "Failed to start Fabric network"
        return 1
    fi
}

# Deploy Chaincode
deploy_chaincode() {
    info "=========================================="
    info "Deploying MedTwin Chaincode"
    info "=========================================="
    
    cd "$NETWORK_DIR"
    
    # Check if chaincode is already deployed
    if docker exec cli peer lifecycle chaincode querycommitted \
        -C healthcare-channel 2>/dev/null | grep -q "medtwin"; then
        warn "Chaincode already deployed"
        return 0
    fi
    
    info "Running chaincode deployment script..."
    if bash deploy-chaincode.sh; then
        success "Chaincode deployed successfully"
        return 0
    else
        error "Failed to deploy chaincode"
        return 1
    fi
}

# Setup Backend
setup_backend() {
    info "=========================================="
    info "Setting Up Backend API"
    info "=========================================="
    
    cd "$BACKEND_DIR"
    
    info "Installing npm dependencies..."
    npm install --quiet
    
    info "Importing admin certificates..."
    node import-admin-certs.js
    
    success "Backend setup complete"
    return 0
}

# Start Backend Server
start_backend() {
    info "=========================================="
    info "Starting Backend API Server"
    info "=========================================="
    
    cd "$BACKEND_DIR"
    
    info "Starting Express server on port 3000..."
    npm start &
    BACKEND_PID=$!
    
    # Wait for server to be ready (localhost:3000)
    if wait_for_port localhost 3000; then
        success "Backend API server started (PID: $BACKEND_PID)"
        return 0
    else
        error "Failed to start backend server"
        return 1
    fi
}

# Check System Status
check_status() {
    info "=========================================="
    info "System Status Check"
    info "=========================================="
    
    # Check Docker containers
    info "Checking Docker containers..."
    if docker ps | grep -q "peer0.hospital.com"; then
        success "Fabric peers running"
    else
        error "Fabric peers not running"
    fi
    
    if docker ps | grep -q "orderer.example.com"; then
        success "Orderer running"
    else
        error "Orderer not running"
    fi
    
    # Check API
    info "Checking API server..."
    if curl -s http://localhost:3000/health | grep -q "OK"; then
        success "API server running"
    else
        warn "API server not responding"
    fi
    
    echo ""
}

# View Docker Logs
view_logs() {
    info "=========================================="
    info "Docker Logs"
    info "=========================================="
    
    echo ""
    info "Select container to view logs:"
    echo "1) Orderer"
    echo "2) Hospital Peer"
    echo "3) Insurance Peer"
    echo "4) Hospital CouchDB"
    echo "5) Insurance CouchDB"
    echo ""
    
    read -p "Enter choice (1-5): " choice
    
    case $choice in
        1) docker logs -f orderer.example.com ;;
        2) docker logs -f peer0.hospital.com ;;
        3) docker logs -f peer0.insurance.com ;;
        4) docker logs -f couchdb-hospital ;;
        5) docker logs -f couchdb-insurance ;;
        *) error "Invalid choice" ;;
    esac
}

# Stop System
stop_system() {
    info "=========================================="
    info "Stopping MedTwin System"
    info "=========================================="
    
    # Kill backend process
    if pgrep -f "node server.js" > /dev/null; then
        info "Stopping backend API server..."
        pkill -f "node server.js" || true
        sleep 2
        success "Backend API server stopped"
    fi
    
    # Stop Docker containers
    if [ -d "$NETWORK_DIR" ]; then
        cd "$NETWORK_DIR"
        info "Stopping Docker containers..."
        docker-compose down -v 2>/dev/null || true
        success "Docker containers stopped"
    fi
    
    echo ""
    warn "To clean up volumes and networks completely, run:"
    warn "  docker volume prune"
    warn "  docker network prune"
}

# Start Complete System
start_system() {
    info "=========================================="
    info "🚀 MedTwin Healthcare Blockchain"
    info "=========================================="
    echo ""
    
    # Prerequisites check
    check_docker
    echo ""
    
    # Start components
    start_network || exit 1
    echo ""
    
    deploy_chaincode || exit 1
    echo ""
    
    setup_backend || exit 1
    echo ""
    
    start_backend || exit 1
    echo ""
    
    # Final status
    info "=========================================="
    info "✅ MedTwin System Ready!"
    info "=========================================="
    echo ""
    info "API Server: http://localhost:3000"
    info "Health Check: curl http://localhost:3000/health"
    echo ""
    info "Next steps:"
    echo "  1. Test API endpoints (see backend/README.md)"
    echo "  2. Run tests: cd $NETWORK_DIR && bash test-chaincode.sh"
    echo "  3. Run benchmarks: cd $CALIPER_DIR && bash run-benchmark.sh"
    echo ""
    info "To stop the system, run: ./run.sh stop"
    echo ""
}

# Display help
show_help() {
    echo "Usage: $0 [COMMAND]"
    echo ""
    echo "Commands:"
    echo "  start       Start the complete MedTwin system (default)"
    echo "  stop        Stop all services"
    echo "  status      Check system status"
    echo "  logs        View Docker container logs"
    echo "  help        Show this help message"
    echo ""
    echo "Examples:"
    echo "  ./run.sh              # Start everything"
    echo "  ./run.sh status       # Check if system is running"
    echo "  ./run.sh stop         # Stop all services"
    echo "  ./run.sh logs         # View logs"
}

# Main execution
main() {
    local command="${1:-start}"
    
    case "$command" in
        start)
            start_system
            ;;
        stop)
            stop_system
            ;;
        status)
            check_status
            ;;
        logs)
            view_logs
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            error "Unknown command: $command"
            show_help
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
