# MedTwin Healthcare Blockchain

A comprehensive healthcare data management system built on **Hyperledger Fabric** that enables secure sharing of medical records, patient management, and insurance claims processing between hospitals and insurance providers.

## 🏗️ Project Architecture

```
MedTwinChain/
├── backend/                    # Express.js REST API
│   ├── controllers/            # Business logic
│   ├── middleware/             # Auth & error handling
│   ├── routes/                 # API endpoints
│   ├── fabric/                 # Fabric SDK integration
│   ├── config/                 # Configuration files
│   └── README.md              # API documentation
├── network/                    # Hyperledger Fabric network
│   ├── chaincode/              # Smart contracts (Go)
│   ├── config/                 # Network configuration
│   ├── crypto-config/          # Generated certificates
│   ├── channel-artifacts/      # Channel configurations
│   ├── docker-compose.yaml     # Docker network
│   ├── deploy-chaincode.sh     # Deployment script
│   └── test-chaincode.sh       # Testing script
├── caliper/                    # Performance benchmarking
│   ├── benchmarks/             # Test configurations
│   ├── workloads/              # Test workloads
│   ├── networks/               # Caliper network configs
│   └── run-benchmark.sh        # Benchmark runner
└── setup-caliper.sh            # Caliper setup script
```

## ✨ Features

### 📋 Patient Management

- Patient registration with consent tracking
- Secure patient profile updates
- Patient-controlled access permissions
- Comprehensive access logging

### 🏥 Medical Records

- Create and store diverse medical record types (diagnosis, lab, imaging, prescriptions)
- IPFS integration for storing large files
- Query records by patient
- Full audit trail with access logs

### 🤖 Digital Twin (AI/ML Integration)

- Store and manage AI-powered patient digital twins
- Track simulation results via IPFS
- Risk predictions and model versioning
- AI model metadata storage

### 💰 Insurance Claims

- Submit insurance claims linked to medical records
- Multi-step approval workflow (submit → approve/reject)
- Real-time claim status tracking
- Cross-organizational visibility (Hospital ↔ Insurance)

### 🔒 Security & Privacy

- **Organization-based access control** (Hospital MSP, Insurance MSP)
- Patient-controlled data sharing
- Comprehensive audit trails
- TLS/SSL encrypted communication
- Role-based permissions

## 🚀 Quick Start

### Prerequisites

- Docker & Docker Compose
- Node.js 14+
- npm

### System Requirements

- CPU: 4+ cores recommended
- RAM: 8GB minimum
- Disk: 10GB free space

### Step 1: Start Fabric Network

```bash
cd network
docker-compose up -d
```

This starts:

- Orderer service
- Hospital peer with CouchDB
- Insurance peer with CouchDB
- Fabric CA for both organizations

> The network container startup does **not** yet create or join the channel; the next step will handle that automatically.

**Verify network is running:**

```bash
docker ps | grep -E "peer0|orderer|couchdb"
```

### Step 2: Deploy Chaincode

```bash
cd network
bash deploy-chaincode.sh
```

The deployment script will ensure the channel exists and both peers are
joined before packaging and installing the chaincode. It also checks for prior
installation, approvals and commit sequence; the steps are skipped when the
definition is already up to date. As a result the script is **idempotent** –
feel free to run it repeatedly when developing or upgrading, and it will only
make changes when something actually needs to be updated.

> **⚠️ Chaincode package size:**
> If the `network/chaincode/healthcare` directory contains old archives
> (e.g. `*.tar.gz`) or generated files like `config_block.pb`, the
> resulting package may exceed Fabric's size limit and installation will
> fail with a `ResourceExhausted` error. The deployment script automatically
> cleans these artifacts before packaging, but you can also remove them
> manually or run `./clean.sh`.

**Expected output:**

- ✓ Chaincode packaged
- ✓ Installed on Hospital peer
- ✓ Installed on Insurance peer
- ✓ Approved for both organizations
- ✓ Committed to channel

### Step 3: Start Backend API

```bash
cd backend
npm install
node import-admin-certs.js    # Import admin certificates
npm start                      # Starts on http://localhost:3000
```

**Verify API is running:**

```bash
curl http://localhost:3000/health
```

Expected response:

```json
{
  "status": "OK",
  "message": "MedTwin API is running"
}
```

### Step 4: Run Performance Benchmarks (Optional)

```bash
cd caliper
npm install
bash run-benchmark.sh
```

Results will be saved in `report.html`

---

## 📚 API Documentation

Full API documentation is available in [backend/README.md](backend/README.md)

### Example API Calls

**Register a Patient:**

```bash
curl -X POST http://localhost:3000/api/patients/register \
  -H "Content-Type: application/json" \
  -d '{
    "patientID": "P001",
    "name": "John Doe",
    "dateOfBirth": "1985-05-15",
    "gender": "Male",
    "phone": "555-1234",
    "email": "john@example.com",
    "registeredBy": "HOSP001"
  }'
```

**Create Medical Record:**

```bash
curl -X POST http://localhost:3000/api/records \
  -H "Content-Type: application/json" \
  -d '{
    "recordID": "R001",
    "patientID": "P001",
    "doctorID": "DR001",
    "hospitalID": "HOSP001",
    "recordType": "diagnosis",
    "diagnosis": "Hypertension",
    "treatmentPlan": "Medication",
    "labResults": "BP 140/90",
    "prescription": "Lisinopril 10mg"
  }'
```

**Submit Insurance Claim:**

```bash
curl -X POST http://localhost:3000/api/claims \
  -H "Content-Type: application/json" \
  -d '{
    "claimID": "CLM001",
    "patientID": "P001",
    "submittedBy": "HOSP001",
    "recordIDs": ["R001"],
    "claimAmount": 5000.00
  }'
```

---

## 📊 Chaincode Functions

The MedTwin chaincode provides the following functions:

### Patient Operations

- `RegisterPatient(patientID, name, dob, gender, phone, email, registeredBy)`
- `GetPatient(patientID)`
- `UpdatePatient(patientID, name, phone, email)`
- `GrantAccess(patientID, providerID)`
- `RevokeAccess(patientID, providerID)`
- `QueryAllPatients()`

### Medical Record Operations

- `CreateMedicalRecord(recordID, patientID, doctorID, hospitalID, recordType, diagnosis, treatmentPlan, labResults, imagingHash, prescription)`
- `GetMedicalRecord(recordID)`
- `QueryRecordsByPatient(patientID)`
- `QueryRecordsByType(recordType)`

### Digital Twin Operations

- `CreateDigitalTwin(twinID, patientID, modelVersion, simulationHash, riskPredictions, aiModelMetadata)`
- `GetDigitalTwin(twinID)`
- `UpdateDigitalTwin(twinID, simulationHash, riskPredictions, updatedBy)`
- `QueryTwinVersions(twinID)`

### Insurance Claim Operations

- `SubmitClaim(claimID, patientID, submittedBy, recordIDs, claimAmount)`
- `GetClaim(claimID)`
- `ApproveClaim(claimID, reviewedBy, comments)`
- `RejectClaim(claimID, reviewedBy, comments)`
- `QueryClaimsByPatient(patientID)`
- `QueryClaimsByStatus(status)`

---

## 🔧 Configuration

### Fabric Network Configuration

- **Channel Name:** `healthcare-channel`
- **Chaincode Name:** `medtwin`
- **Chaincode Language:** Go
- **Fabric Version:** 2.5

### Organizations

- **Hospital MSP:** `HospitalMSP`
  - Peer: `peer0.hospital.com:7051`
  - CA: `ca-hospital:7054`
- **Insurance MSP:** `InsuranceMSP`
  - Peer: `peer0.insurance.com:8051`
  - CA: `ca-insurance:8054`

- **Orderer:** `orderer.example.com:7050`

### Endorsement Policy

```
OR('HospitalMSP.member','InsuranceMSP.member')
```

---

## 📈 Performance Benchmarks

Run comprehensive performance tests using Hyperledger Caliper:

```bash
cd caliper
./run-benchmark.sh
```

**Test Scenarios:**

- Patient Registration (Low/Medium/High load)
- Patient Queries
- Medical Record Creation
- Insurance Claim Submission
- Mixed Workload

**Configuration:**

- **Workers:** 5
- **Transactions per Worker:** 100-1000
- **Transaction Rate:** 10-100 TPS
- **Report:** `report.html`

---

## 🛠️ Development

### Logs Directory

Application logs are stored in `backend/logs/`:

- `error.log` - Error messages only
- `all.log` - All log levels

### Environment Variables

See [backend/.env[(.env) for configuration options

### Testing Chaincode Functions

```bash
cd network
bash test-chaincode.sh
```

---

## 🐛 Troubleshooting

### Network Issues

```bash
# Check running containers
docker ps

# View container logs
docker logs peer0.hospital.com
docker logs orderer.example.com

# Check network health
docker network inspect fabric_network
```

### Chaincode Deployment Issues

```bash
# Check if chaincode is installed
docker exec cli peer lifecycle chaincode queryinstalled

# Check commit status
docker exec cli peer lifecycle chaincode querycommitted \
  --channelID healthcare-channel
```

### API Connection Issues

```bash
# Test connection profile
node check-enrollment.js

# Import admin certificates
node import-admin-certs.js

# Verify wallet
ls -la backend/wallet/
```

### Reset Everything

```bash
# Stop network
docker-compose down

# Clean volumes
docker volume prune

# Remove old chaincode
docker rmi $(docker images | grep "medtwin" | awk '{print $3}')

# Restart
docker-compose up -d
```

---

## 📁 Directory Details

### `/backend`

Express.js REST API server with Fabric SDK integration

- Controllers handle business logic
- Middleware for authentication and error handling
- Routes map HTTP endpoints to controllers
- Fabric network integration

### `/network`

Hyperledger Fabric network setup and chaincode

- `chaincode/` - Go smart contracts
- `config/` - Network configuration files
- `crypto-config/` - Generated cryptographic materials
- `channel-artifacts/` - Channel configuration blocks
- Docker Compose for container orchestration

### `/caliper`

Performance testing framework

- Benchmark configurations
- Workload modules for different scenarios
- Connection profiles for organizations
- Report generation

---

## 📋 Data Models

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
  "createdAt": "2025-02-10T10:00:00Z",
  "updatedAt": "2025-02-10T10:00:00Z"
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
  "timestamp": "2025-02-10T10:00:00Z",
  "accessLog": []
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
  "reviewedBy": "INS001",
  "submittedAt": "2025-02-10T10:00:00Z",
  "reviewedAt": "2025-02-10T11:00:00Z",
  "comments": "Approved for reimbursement"
}
```

---

## 📝 License./clean.sh # answer “yes” and optionally remove chaincode artifacts

MIT

## 👥 Contributors

MedTwin Development Team

## 📞 Support

For issues, questions, or contributions, please refer to the specific component documentation:

- Backend API: [backend/README.md](backend/README.md)
- Fabric Network: [network/README.md](network/README.md) or [network/chaincode/healthcare/README.md](network/chaincode/healthcare/README.md)
- Caliper Benchmarks: [caliper/README.md](caliper/README.md)

---

**Last Updated:** February 2025
**Fabric Version:** 2.5
**Node.js Version:** 14+
