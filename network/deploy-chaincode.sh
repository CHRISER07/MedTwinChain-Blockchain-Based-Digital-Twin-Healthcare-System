#!/bin/bash

################################################################################
# MedTwin Chaincode Deployment Script
# Packages, installs, approves, and commits the chaincode
################################################################################

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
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
echo -e "${BLUE}   MedTwin Chaincode Deployment${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Configuration
CHANNEL_NAME="healthcare-channel"
CC_NAME="medtwin"
CC_VERSION="1.3"
CC_SEQUENCE=1
CC_PATH="chaincode/healthcare"
CC_LANG="golang"
ENDORSEMENT_POLICY="OR('HospitalMSP.member','InsuranceMSP.member')"

# Pre-flight checks
info "Running pre-flight checks..."

# Check if Docker daemon is running
if ! docker ps &> /dev/null; then
    error "Docker daemon is not running"
fi

# Check if CLI container exists
if ! docker ps -a | grep -q " cli$"; then
    error "CLI container not found. Please start the network with: docker-compose up -d"
fi

# Check if CLI container is running
if ! docker ps | grep -q " cli$"; then
    error "CLI container is not running"
fi

success "Pre-flight checks passed"

info "Configuration:"
echo "  Channel: $CHANNEL_NAME"
echo "  Chaincode: $CC_NAME"
echo "  Version: $CC_VERSION"
echo "  Language: $CC_LANG"
echo "  Path: $CC_PATH"
echo "  Policy: $ENDORSEMENT_POLICY"
echo ""

# Ensure channel exists and both peers have joined
info "Step 0: Ensuring channel $CHANNEL_NAME exists and peers are joined..."
# create channel if it does not exist
if ! docker exec cli peer channel list | grep -q "$CHANNEL_NAME"; then
    info "Creating channel $CHANNEL_NAME..."
    docker exec cli peer channel create \
        -o orderer.example.com:7050 \
        -c $CHANNEL_NAME \
        -f ./channel-artifacts/${CHANNEL_NAME}.tx \
        --outputBlock ./channel-artifacts/${CHANNEL_NAME}.block \
        --tls \
        --cafile /opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem
    success "Channel $CHANNEL_NAME created"
else
    info "Channel $CHANNEL_NAME already exists"
fi

# have each peer join the channel if not already
for PEER_ENV in \
    "-e CORE_PEER_TLS_ENABLED=true -e CORE_PEER_LOCALMSPID=HospitalMSP -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp -e CORE_PEER_ADDRESS=peer0.hospital.com:7051" \
    "-e CORE_PEER_TLS_ENABLED=true -e CORE_PEER_LOCALMSPID=InsuranceMSP -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/peers/peer0.insurance.com/tls/ca.crt -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/users/Admin@insurance.com/msp -e CORE_PEER_ADDRESS=peer0.insurance.com:8051"; do
    # check if peer already joined
    if ! docker exec $PEER_ENV cli peer channel list | grep -q "$CHANNEL_NAME"; then
        info "Peer joining channel: $(echo $PEER_ENV | grep -o "CORE_PEER_LOCALMSPID=[^ ]*" | cut -d= -f2)"
        docker exec $PEER_ENV cli peer channel join -b ./channel-artifacts/${CHANNEL_NAME}.block
        success "Peer joined channel"
    else
        info "Peer already joined channel: $(echo $PEER_ENV | grep -o "CORE_PEER_LOCALMSPID=[^ ]*" | cut -d= -f2)"
    fi
done

echo ""
# Step 1: Prepare and package chaincode
info "Step 1: Preparing chaincode directory..."
# remove any previous package archives or extraneous files that might
# inflate the package size. Those often accumulate when you build or
# repackage multiple times in the same folder.
if [ -d "${CC_PATH}" ]; then
    find "${CC_PATH}" -maxdepth 1 -type f -name "*.tar.gz" -delete || true
    rm -rf "${CC_PATH}/chaincode" || true
    rm -f "${CC_PATH}/config_block.pb" || true
fi

info "Step 1: Packaging chaincode..."
docker exec cli peer lifecycle chaincode package ${CC_NAME}.tar.gz \
    --path ${CC_PATH} \
    --lang ${CC_LANG} \
    --label ${CC_NAME}_${CC_VERSION}

if [ $? -eq 0 ]; then
    success "Chaincode packaged successfully"
else
    error "Failed to package chaincode"
fi

# Step 2: Install on Hospital Peer
info "Step 2: Installing chaincode on Hospital peer..."
# skip if already installed
if docker exec -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID="HospitalMSP" \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
    -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
    cli peer lifecycle chaincode queryinstalled | grep -q "${CC_NAME}_${CC_VERSION}"; then
    warn "Chaincode already installed on Hospital peer"
    success "Installed on Hospital peer"
else
    docker exec -e CORE_PEER_TLS_ENABLED=true \
        -e CORE_PEER_LOCALMSPID="HospitalMSP" \
        -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
        -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
        -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
        cli peer lifecycle chaincode install ${CC_NAME}.tar.gz
    if [ $? -eq 0 ]; then
        success "Installed on Hospital peer"
    else
        error "Failed to install on Hospital peer"
    fi
fi

# Step 3: Install on Insurance Peer
info "Step 3: Installing chaincode on Insurance peer..."
# skip if already installed
if docker exec -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID="InsuranceMSP" \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/peers/peer0.insurance.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/users/Admin@insurance.com/msp \
    -e CORE_PEER_ADDRESS=peer0.insurance.com:8051 \
    cli peer lifecycle chaincode queryinstalled | grep -q "${CC_NAME}_${CC_VERSION}"; then
    warn "Chaincode already installed on Insurance peer"
    success "Installed on Insurance peer"
else
    docker exec -e CORE_PEER_TLS_ENABLED=true \
        -e CORE_PEER_LOCALMSPID="InsuranceMSP" \
        -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/peers/peer0.insurance.com/tls/ca.crt \
        -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/users/Admin@insurance.com/msp \
        -e CORE_PEER_ADDRESS=peer0.insurance.com:8051 \
        cli peer lifecycle chaincode install ${CC_NAME}.tar.gz
    if [ $? -eq 0 ]; then
        success "Installed on Insurance peer"
    else
        error "Failed to install on Insurance peer"
    fi
fi

# Step 4: Query installed chaincode and get package ID
info "Step 4: Getting package ID..."
PACKAGE_ID=$(docker exec -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID="HospitalMSP" \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
    -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
    cli peer lifecycle chaincode queryinstalled | grep ${CC_NAME}_${CC_VERSION} | awk '{print $3}' | sed 's/,$//')

echo "   Package ID: $PACKAGE_ID"
success "Package ID obtained"

# Step 5: Approve chaincode for Hospital
info "Step 5: Approval by HospitalMSP"
# skip if already approved
if docker exec -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID="HospitalMSP" \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
    -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
    cli peer lifecycle chaincode queryapproved -C ${CHANNEL_NAME} -n ${CC_NAME} 2>/dev/null | grep -q "${CC_NAME}"; then
    warn "HospitalMSP has already approved definition"
    success "Approved for HospitalMSP"
else
    docker exec -e CORE_PEER_TLS_ENABLED=true \
        -e CORE_PEER_LOCALMSPID="HospitalMSP" \
        -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
        -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
        -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
        cli peer lifecycle chaincode approveformyorg \
        -o orderer.example.com:7050 \
        --ordererTLSHostnameOverride orderer.example.com \
        --channelID ${CHANNEL_NAME} \
        --name ${CC_NAME} \
        --version ${CC_VERSION} \
        --package-id ${PACKAGE_ID} \
        --sequence ${CC_SEQUENCE} \
        --signature-policy "${ENDORSEMENT_POLICY}" \
        --tls \
        --cafile /opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem
    if [ $? -eq 0 ]; then
        success "Approved for HospitalMSP"
    else
        error "Failed to approve for HospitalMSP"
    fi
fi

# Step 6: Approve chaincode for Insurance
info "Step 6: Approval by InsuranceMSP"
# skip if already approved
if docker exec -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID="InsuranceMSP" \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/peers/peer0.insurance.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/users/Admin@insurance.com/msp \
    -e CORE_PEER_ADDRESS=peer0.insurance.com:8051 \
    cli peer lifecycle chaincode queryapproved -C ${CHANNEL_NAME} -n ${CC_NAME} 2>/dev/null | grep -q "${CC_NAME}"; then
    warn "InsuranceMSP has already approved definition"
    success "Approved for InsuranceMSP"
else
    docker exec -e CORE_PEER_TLS_ENABLED=true \
        -e CORE_PEER_LOCALMSPID="InsuranceMSP" \
        -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/peers/peer0.insurance.com/tls/ca.crt \
        -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/users/Admin@insurance.com/msp \
        -e CORE_PEER_ADDRESS=peer0.insurance.com:8051 \
        cli peer lifecycle chaincode approveformyorg \
        -o orderer.example.com:7050 \
        --ordererTLSHostnameOverride orderer.example.com \
        --channelID ${CHANNEL_NAME} \
        --name ${CC_NAME} \
        --version ${CC_VERSION} \
        --package-id ${PACKAGE_ID} \
        --sequence ${CC_SEQUENCE} \
        --signature-policy "${ENDORSEMENT_POLICY}" \
        --tls \
        --cafile /opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem
    if [ $? -eq 0 ]; then
        success "Approved for InsuranceMSP"
    else
        error "Failed to approve for InsuranceMSP"
    fi
fi

# Step 7: Checking commit readiness (and skip if already committed at this sequence)
# first see what sequence is already committed, if any
CURRENT_SEQ=$(docker exec -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID="HospitalMSP" \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
    -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
    cli peer lifecycle chaincode querycommitted \
        --channelID ${CHANNEL_NAME} \
        --name ${CC_NAME} 2>/dev/null | grep Sequence | sed -E 's/.*Sequence: *([0-9]+).*/\1/' || echo "")

if [ -n "$CURRENT_SEQ" ] && [ "$CURRENT_SEQ" -ge "$CC_SEQUENCE" ]; then
    warn "Chaincode already committed at sequence $CURRENT_SEQ, skipping readiness/commit steps"
else
    info "Step 7: Checking commit readiness..."
    docker exec -e CORE_PEER_TLS_ENABLED=true \
        -e CORE_PEER_LOCALMSPID="HospitalMSP" \
        -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
        -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
        -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
        cli peer lifecycle chaincode checkcommitreadiness \
        --channelID ${CHANNEL_NAME} \
        --name ${CC_NAME} \
        --version ${CC_VERSION} \
        --sequence ${CC_SEQUENCE} \
        --signature-policy "${ENDORSEMENT_POLICY}" \
        --tls \
        --cafile /opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem \
        --output json

    success "Commit readiness checked"
fi

# Step 8: Commit chaincode (if necessary)
if [ -n "$CURRENT_SEQ" ] && [ "$CURRENT_SEQ" -ge "$CC_SEQUENCE" ]; then
    info "Chaincode already committed at sequence $CURRENT_SEQ, skipping commit"
    success "Chaincode committed successfully"
else
    info "Step 8: Committing chaincode..."
    docker exec -e CORE_PEER_TLS_ENABLED=true \
        -e CORE_PEER_LOCALMSPID="HospitalMSP" \
        -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
        -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
        -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
        cli peer lifecycle chaincode commit \
        -o orderer.example.com:7050 \
        --ordererTLSHostnameOverride orderer.example.com \
        --channelID ${CHANNEL_NAME} \
        --name ${CC_NAME} \
        --version ${CC_VERSION} \
        --sequence ${CC_SEQUENCE} \
        --signature-policy "${ENDORSEMENT_POLICY}" \
        --tls \
        --cafile /opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem \
        --peerAddresses peer0.hospital.com:7051 \
        --tlsRootCertFiles /opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
        --peerAddresses peer0.insurance.com:8051 \
        --tlsRootCertFiles /opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/peers/peer0.insurance.com/tls/ca.crt

    if [ $? -eq 0 ]; then
        success "Chaincode committed successfully"
    else
        error "Failed to commit chaincode"
    fi
fi

# Step 9: Query committed chaincode
info "Step 9: Querying committed chaincode..."
docker exec -e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID="HospitalMSP" \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
    -e CORE_PEER_ADDRESS=peer0.hospital.com:7051 \
    cli peer lifecycle chaincode querycommitted \
    --channelID ${CHANNEL_NAME} \
    --name ${CC_NAME}

echo ""
echo -e "${BLUE}========================================${NC}"
success "Deployment Completed Successfully!"
echo -e "${BLUE}========================================${NC}"
echo ""
info "Chaincode '$CC_NAME' version $CC_VERSION is now active on channel '$CHANNEL_NAME'"
echo ""