# MedTwin Chaincode Documentation

## Overview

MedTwin is a comprehensive healthcare blockchain chaincode built on Hyperledger Fabric. It manages patient records, medical data, digital twins, and insurance claims with strong access control and audit capabilities.

## Features

### 📋 Patient Management

- Register and manage patient profiles
- Patient-controlled access permissions
- Consent management
- Link to digital twin data

### 🏥 Medical Records

- Create and store medical records
- Support for multiple record types (diagnosis, lab, imaging, prescriptions)
- IPFS integration for large files (images, documents)
- Comprehensive access logging

### 🤖 Digital Twin (MedTwin)

- Create and manage AI-powered patient digital twins
- Store simulation results (via IPFS hashes)
- Track risk predictions
- Version history for model updates

### 💰 Insurance Claims

- Submit claims linked to medical records
- Approve/reject claim workflow
- Track claim status
- Multi-organization visibility

### 🔒 Security & Privacy

- Organization-based access control (Hospital MSP, Insurance MSP)
- Patient-controlled data sharing
- Comprehensive audit trails
- Support for private data collections

## Data Structures

### Patient

```json
{
  "patientID": "P001",
  "name": "John Doe",
  "dateOfBirth": "1985-05-15",
  "gender": "Male",
  "phone": "555-1234",
  "email": "john@email.com",
  "medTwinID": "TWIN001",
  "consentGiven": true,
  "registeredBy": "HOSP001",
  "accessList": ["HOSP001", "DOC001"],
  "createdAt": "2025-11-19T10:00:00Z",
  "updatedAt": "2025-11-19T10:00:00Z"
}
```

### Medical Record

```json
{
  "recordID": "REC001",
  "patientID": "P001",
  "doctorID": "DOC001",
  "hospitalID": "HOSP001",
  "recordType": "diagnosis",
  "diagnosis": "Hypertension",
  "treatmentPlan": "Medication prescribed",
  "labResults": "BP: 140/90",
  "imagingHash": "QmImageHash123",
  "prescription": "Lisinopril 10mg",
  "timestamp": "2025-11-19T10:00:00Z"
}
```

### Digital Twin

```json
{
  "twinID": "TWIN001",
  "patientID": "P001",
  "modelVersion": "v1.0",
  "simulationHash": "QmSimHash456",
  "riskPredictions": {
    "diabetes": "low",
    "cardiac": "medium",
    "stroke": "low"
  },
  "aiModelMetadata": "AI Model v1.0 - Accuracy: 94%",
  "lastUpdated": "2025-11-19T10:00:00Z",
  "updatedBy": "HOSP001"
}
```

### Insurance Claim

```json
{
  "claimID": "CLAIM001",
  "patientID": "P001",
  "recordIDs": ["REC001", "REC002"],
  "claimAmount": 5000.0,
  "status": "approved",
  "submittedBy": "HOSP001",
  "reviewedBy": "INS_AGENT001",
  "submittedAt": "2025-11-19T10:00:00Z",
  "reviewedAt": "2025-11-19T11:00:00Z",
  "comments": "Claim approved after review"
}
```

## Installation & Deployment

### Prerequisites

- Hyperledger Fabric 2.5 network running
- Go 1.20+
- Docker and Docker Compose
- Channel created and peers joined

### Step 1: Setup Chaincode Directory

```bash
cd ~/medtwin/MedTwinChain/network/chaincode/healthcare
mkdir -p go
cd go

# Copy the chaincode files:
# - medtwin.go (main chaincode)
# - go.mod (dependencies)
```

### Step 2: Deploy Chaincode

```bash
cd ~/medtwin/MedTwinChain/network
chmod +x deploy-chaincode.sh
./deploy-chaincode.sh
```

> **Tip:** Ensure the chaincode folder contains only source files. Remove
> any existing tarballs or generated binaries to avoid packaging errors.
> See the root README for more details.

The deployment script will:

1. Package the chaincode
2. Install on both Hospital and Insurance peers
3. Approve for both organizations
4. Commit the chaincode definition to the channel
5. Verify successful deployment

### Step 3: Test Chaincode

```bash
chmod +x test-chaincode.sh
./test-chaincode.sh
```

## Chaincode Functions

### Patient Operations

#### RegisterPatient

Registers a new patient in the system.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"RegisterPatient","Args":["P001","John Doe","1985-05-15","Male","555-1234","john@email.com","HOSP001"]}'
```

#### GetPatient

Retrieves patient information.

```bash
peer chaincode query -C healthcare-channel -n medtwin \
  -c '{"function":"GetPatient","Args":["P001"]}'
```

#### UpdatePatient

Updates patient information.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"UpdatePatient","Args":["P001","John Updated","555-9999","newemail@email.com"]}'
```

#### GrantAccess

Grants a provider access to patient data.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"GrantAccess","Args":["P001","DOC002"]}'
```

#### RevokeAccess

Revokes provider access.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"RevokeAccess","Args":["P001","DOC002"]}'
```

### Medical Record Operations

#### CreateMedicalRecord

Creates a new medical record.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"CreateMedicalRecord","Args":["REC001","P001","DOC001","HOSP001","diagnosis","Hypertension","Medication","BP:140/90","QmHash","Lisinopril"]}'
```

#### GetMedicalRecord

Retrieves a specific medical record.

```bash
peer chaincode query -C healthcare-channel -n medtwin \
  -c '{"function":"GetMedicalRecord","Args":["REC001"]}'
```

#### QueryRecordsByPatient

Retrieves all records for a patient.

```bash
peer chaincode query -C healthcare-channel -n medtwin \
  -c '{"function":"QueryRecordsByPatient","Args":["P001"]}'
```

### Digital Twin Operations

#### CreateDigitalTwin

Creates a digital twin for a patient.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"CreateDigitalTwin","Args":["TWIN001","P001","v1.0","QmHash123","AI Model v1.0","HOSP001","{\"diabetes\":\"low\",\"cardiac\":\"medium\"}"]}'
```

#### UpdateTwinSimulation

Updates twin simulation with new data.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"UpdateTwinSimulation","Args":["TWIN001","QmNewHash","v1.1","HOSP001","{\"diabetes\":\"low\",\"cardiac\":\"high\"}"]}'
```

#### GetDigitalTwin

Retrieves digital twin data.

```bash
peer chaincode query -C healthcare-channel -n medtwin \
  -c '{"function":"GetDigitalTwin","Args":["TWIN001"]}'
```

### Insurance Operations

#### SubmitClaim

Submits an insurance claim.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"SubmitClaim","Args":["CLAIM001","P001","HOSP001","[\"REC001\"]","5000"]}'
```

#### ApproveClaim

Approves a claim (Insurance org only).

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"ApproveClaim","Args":["CLAIM001","INS_AGENT001","Approved after review"]}'
```

#### RejectClaim

Rejects a claim.

```bash
peer chaincode invoke -C healthcare-channel -n medtwin \
  -c '{"function":"RejectClaim","Args":["CLAIM001","INS_AGENT001","Insufficient documentation"]}'
```

#### GetClaim

Retrieves claim details.

```bash
peer chaincode query -C healthcare-channel -n medtwin \
  -c '{"function":"GetClaim","Args":["CLAIM001"]}'
```

#### QueryClaimsByPatient

Retrieves all claims for a patient.

```bash
peer chaincode query -C healthcare-channel -n medtwin \
  -c '{"function":"QueryClaimsByPatient","Args":["P001"]}'
```

## Access Control

### Hospital MSP Permissions

- ✅ Register patients
- ✅ Create/update medical records
- ✅ Create/update digital twins
- ✅ Submit insurance claims
- ✅ Read hospital's own data

### Insurance MSP Permissions

- ✅ Read claims
- ✅ Approve/reject claims
- ✅ Read authorized medical records
- ✅ Access twin risk predictions
- ❌ Cannot create medical records
- ❌ Cannot register patients

### Patient Permissions (via application)

- ✅ View own data
- ✅ Grant/revoke access
- ✅ View access logs
- ✅ Consent management

## Integration with IPFS

Large files (medical images, full simulation data) should be stored in IPFS:

1. Upload file to IPFS
2. Get IPFS hash (e.g., `QmXXXXXXX`)
3. Store hash in chaincode
4. Retrieve file from IPFS using hash

Example:

```bash
# Upload to IPFS
ipfs add medical_image.jpg
# Returns: QmYwAPJzv5CZsnA625s3Xf2nemtYgPpHdWEz79ojWnPbdG

# Store in chaincode
peer chaincode invoke ... \
  -c '{"function":"CreateMedicalRecord","Args":["...", "QmYwAPJzv5CZsnA625s3Xf2nemtYgPpHdWEz79ojWnPbdG", "..."]}'

# Retrieve from IPFS
ipfs get QmYwAPJzv5CZsnA625s3Xf2nemtYgPpHdWEz79ojWnPbdG
```

## Troubleshooting

### Chaincode installation fails

```bash
# Check peer logs
docker logs peer0.hospital.com

# Verify Go module
cd chaincode/healthcare/go
go mod tidy
```

### Approval fails

```bash
# Check commit readiness
peer lifecycle chaincode checkcommitreadiness \
  --channelID healthcare-channel \
  --name medtwin \
  --version 1.0 \
  --sequence 1
```

### Query returns empty

```bash
# Verify chaincode is committed
peer lifecycle chaincode querycommitted \
  --channelID healthcare-channel \
  --name medtwin
```

## Upgrading Chaincode

To upgrade to a new version:

1. Update the chaincode
2. Increment version number
3. Package new version
4. Install on all peers
5. Approve with new sequence number
6. Commit

```bash
# In deploy-chaincode.sh, update:
CC_VERSION="1.1"
CC_SEQUENCE=2
```

## Next Steps

1. **REST API**: Create backend API to interact with chaincode
2. **Frontend**: Build patient/doctor/insurance portals
3. **Private Data**: Implement private data collections for sensitive info
4. **Analytics**: Add analytics and reporting functions
5. **Events**: Subscribe to chaincode events for real-time notifications

## Support

For issues or questions:

- Check Hyperledger Fabric documentation
- Review chaincode logs
- Verify network connectivity
- Ensure proper MSP configuration
