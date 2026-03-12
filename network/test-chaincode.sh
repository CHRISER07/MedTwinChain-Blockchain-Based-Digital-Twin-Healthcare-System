#!/bin/bash

################################################################################
# MedTwin Chaincode Test Script
# Demonstrates and tests major chaincode functions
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

error() {
    echo -e "${RED}❌ $1${NC}"
    exit 1
}

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   MedTwin Chaincode Test Suite${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Pre-flight checks
info "Running pre-flight checks..."

if ! docker ps &> /dev/null; then
    error "Docker daemon is not running"
fi

if ! docker ps | grep -q "peer0.hospital.com"; then
    error "Fabric network is not running. Please start with: cd network && docker-compose up -d"
fi

if ! docker ps | grep -q " cli$"; then
    error "CLI container is not running"
fi

success "Pre-flight checks passed"

# Environment variables for peers
CHANNEL_NAME="healthcare-channel"
CC_NAME="medtwin"

# generate unique IDs for this run to avoid collision with previous data
# use nanoseconds to avoid collisions even when script is run multiple times quickly
TIMESTAMP=$(date +%s%N)
PATIENT_ID="P${TIMESTAMP}"
RECORD_ID="REC${TIMESTAMP}"
CLAIM_ID="CLM${TIMESTAMP}"
CLAIM2_ID="CLM${TIMESTAMP}2"    # second claim to avoid duplicates
TWIN_ID="TWIN${TIMESTAMP}"
# additional entity identifiers for dynamic testing
HOSPITAL_ID="HOSP${TIMESTAMP}"
DOCTOR_ID="DOC${TIMESTAMP}"
INS_AGENT_ID="INS${TIMESTAMP}"

HOSPITAL_ENV="-e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID=HospitalMSP \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/peers/peer0.hospital.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/hospital.com/users/Admin@hospital.com/msp \
    -e CORE_PEER_ADDRESS=peer0.hospital.com:7051"

INSURANCE_ENV="-e CORE_PEER_TLS_ENABLED=true \
    -e CORE_PEER_LOCALMSPID=InsuranceMSP \
    -e CORE_PEER_TLS_ROOTCERT_FILE=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/peers/peer0.insurance.com/tls/ca.crt \
    -e CORE_PEER_MSPCONFIGPATH=/opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/peerOrganizations/insurance.com/users/Admin@insurance.com/msp \
    -e CORE_PEER_ADDRESS=peer0.insurance.com:8051"

ORDERER_ARGS="--orderer orderer.example.com:7050 \
    --ordererTLSHostnameOverride orderer.example.com \
    --tls \
    --cafile /opt/gopath/src/github.com/hyperledger/fabric/peer/crypto/ordererOrganizations/example.com/orderers/orderer.example.com/msp/tlscacerts/tlsca.example.com-cert.pem"

echo ""

# Test 1: Register Patient
echo -e "${YELLOW}Test 1: Registering a patient...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"RegisterPatient","Args":["'"$PATIENT_ID"'","John Doe","1985-05-15","Male","555-1234","john@email.com","'"$HOSPITAL_ID"'"]}' \
    --waitForEvent

success "Patient registered"
echo ""
sleep 3

# Test 2: Query Patient
echo -e "${YELLOW}Test 2: Querying patient data...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode query \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"GetPatient","Args":["'"$PATIENT_ID"'"]}'

success "Patient data retrieved"
echo ""
sleep 2

# Test 3: Create Medical Record
echo -e "${YELLOW}Test 3: Creating medical record...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"CreateMedicalRecord","Args":["'"$RECORD_ID"'","'"$PATIENT_ID"'","'"$DOCTOR_ID"'","'"$HOSPITAL_ID"'","diagnosis","Hypertension","Medication prescribed","BP: 140/90","","Lisinopril 10mg"]}' \
    --waitForEvent

success "Medical record created"
echo ""
sleep 3

# Test 4: Query Medical Record
echo -e "${YELLOW}Test 4: Querying medical record...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode query \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"GetMedicalRecord","Args":["'"$RECORD_ID"'"]}'

success "Medical record retrieved"
echo ""
sleep 2

# Test 5: Submit Insurance Claim
echo -e "${YELLOW}Test 5: Submitting insurance claim...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"SubmitClaim","Args":["'$CLAIM_ID'","'$PATIENT_ID'","'$HOSPITAL_ID'","[\"'$RECORD_ID'\"]","5000.00"]}' \
    --waitForEvent

success "Insurance claim submitted"
echo ""
sleep 3

# Test 6: Query Insurance Claim (Insurance org)
echo -e "${YELLOW}Test 6: Querying insurance claim...${NC}"
docker exec $INSURANCE_ENV cli peer chaincode query \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"GetClaim","Args":["'$CLAIM_ID'"]}'

success "Claim data retrieved"
echo ""
sleep 2

# Test 7: Approve Claim
echo -e "${YELLOW}Test 7: Approving insurance claim...${NC}"
docker exec $INSURANCE_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"ApproveClaim","Args":["'$CLAIM_ID'","'$INS_AGENT_ID'","Approved for reimbursement"]}' \
    --waitForEvent

success "Claim approved"
echo ""

# continue with remaining tests, note that the final summary is printed at the end of the file

# (optional) retrieve a twin if one exists; will fail silently if not
# we will create one next
# echo -e "${GREEN}✓ Digital twin retrieved${NC}\n"
# sleep 2

# Test 8: Create Digital Twin
echo -e "${YELLOW}Test 8: Creating a digital twin for patient $PATIENT_ID...${NC}"
# include ai metadata and the ID of the updater (hospital)
docker exec $HOSPITAL_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"CreateDigitalTwin","Args":["'$TWIN_ID'","'$PATIENT_ID'","v1.0","QmInitialHash","AI Model v1.0","'$HOSPITAL_ID'","{\"risk\":\"normal\"}"]}' \
    --waitForEvent

echo -e "${GREEN}✓ Digital twin created${NC}\n"
sleep 2

# Test 9: Update Twin Simulation
echo -e "${YELLOW}Test 9: Updating twin simulation...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"UpdateTwinSimulation","Args":["'$TWIN_ID'","QmTwinHash456","v1.1","'$HOSPITAL_ID'","{\"diabetes\":\"low\",\"cardiac\":\"high\"}"]}' \
    --waitForEvent

echo -e "${GREEN}✓ Twin simulation updated${NC}\n"
sleep 3

# Test 10: Submit Insurance Claim (second)
echo -e "${YELLOW}Test 10: Submitting second insurance claim...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"SubmitClaim","Args":["'"$CLAIM2_ID"'","'"$PATIENT_ID"'","'"$HOSPITAL_ID"'","[\"'"$RECORD_ID"'\"]","5000.00"]}' \
    --waitForEvent

echo -e "${GREEN}✓ Insurance claim submitted${NC}\n"
sleep 3

# Test 11: Query Claim (from Insurance perspective)
echo -e "${YELLOW}Test 11: Querying claim from Insurance org...${NC}"
docker exec $INSURANCE_ENV cli peer chaincode query \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"GetClaim","Args":["'$CLAIM2_ID'"]}'

echo -e "${GREEN}✓ Claim retrieved by insurance${NC}\n"
sleep 2

# Test 12: Approve Claim
echo -e "${YELLOW}Test 12: Approving insurance claim...${NC}"
docker exec $INSURANCE_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"ApproveClaim","Args":["'$CLAIM2_ID'","'$INS_AGENT_ID'","Claim approved after review"]}' \
    --waitForEvent

echo -e "${GREEN}✓ Claim approved${NC}\n"
sleep 3

# Test 13: Grant Access
echo -e "${YELLOW}Test 13: Granting provider access...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode invoke \
    $ORDERER_ARGS \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"GrantAccess","Args":["'$PATIENT_ID'","'$DOCTOR_ID'"]}' \
    --waitForEvent

echo -e "${GREEN}✓ Access granted${NC}\n"
sleep 3

# Test 14: Query Records by Patient
echo -e "${YELLOW}Test 14: Querying all records for patient...${NC}"
docker exec $HOSPITAL_ENV cli peer chaincode query \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"QueryRecordsByPatient","Args":["'$PATIENT_ID'"]}'

echo -e "${GREEN}✓ All patient records retrieved${NC}\n"
sleep 2

# Test 15: Query Claims by Patient
echo -e "${YELLOW}Test 15: Querying all claims for patient...${NC}"
docker exec $INSURANCE_ENV cli peer chaincode query \
    -C $CHANNEL_NAME \
    -n $CC_NAME \
    -c '{"function":"QueryClaimsByPatient","Args":["'$PATIENT_ID'"]}'

echo -e "${GREEN}✓ All patient claims retrieved${NC}\n"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}   ✓ All Tests Completed Successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Summary of tested operations:"
echo "  ✓ Patient registration and querying"
echo "  ✓ Medical record creation and retrieval"
echo "  ✓ Digital twin creation and updates"
echo "  ✓ Insurance claim submission and approval"
echo "  ✓ Access control management"
echo "  ✓ Query operations"
echo ""
