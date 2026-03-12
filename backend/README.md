# MedTwin Backend API

REST API for the MedTwin Healthcare Blockchain system powered by Hyperledger Fabric.

## Overview

The MedTwin Backend provides secure access to blockchain operations including:

- Patient registration and management
- Medical record creation and querying
- Insurance claim submission and processing
- Access control and audit logging

## Prerequisites

- Node.js 14+ and npm
- Hyperledger Fabric network running (see [network setup](../network/README.md))
- Docker and Docker Compose

## Installation

```bash
cd backend
npm install
```

## Configuration

Create or update `.env` file with your configuration:

```env
PORT=3000
NODE_ENV=development
LOG_LEVEL=debug

# Fabric Configuration
FABRIC_CHANNEL=healthcare-channel
FABRIC_CHAINCODE=medtwin
TLS_ENABLED=true
DISCOVERY_ENABLED=false

# CA URLs
CA_HOSPITAL_URL=https://localhost:7054
CA_INSURANCE_URL=https://localhost:8054

# Peer URLs
PEER_HOSPITAL_URL=grpcs://localhost:7051
PEER_INSURANCE_URL=grpcs://localhost:8051

# Orderer URL
ORDERER_URL=grpcs://localhost:7050

# Transaction Timeouts
TX_TIMEOUT=30000
ENDORSE_TIMEOUT=30000
SUBMIT_TIMEOUT=30000
```

## Running the Server

### Development Mode

```bash
npm run dev
```

### Production Mode

```bash
npm start
```

The API will be available at `http://localhost:3000`

## API Endpoints

### Health Check

```bash
GET /health
```

### Patient Management

**Register Patient**

```bash
POST /api/patients/register
Content-Type: application/json

{
  "patientID": "P001",
  "name": "John Doe",
  "dateOfBirth": "1985-05-15",
  "gender": "Male",
  "phone": "555-1234",
  "email": "john@example.com",
  "registeredBy": "HOSP001"
}
```

**Get Patient**

```bash
GET /api/patients/:patientID
```

**Update Patient**

```bash
PUT /api/patients/:patientID
Content-Type: application/json

{
  "name": "John Smith",
  "phone": "555-5678",
  "email": "john.smith@example.com"
}
```

**Grant Access**

```bash
POST /api/patients/:patientID/grant-access
Content-Type: application/json

{
  "providerID": "DOC001"
}
```

**Revoke Access**

```bash
POST /api/patients/:patientID/revoke-access
Content-Type: application/json

{
  "providerID": "DOC001"
}
```

### Medical Records

**Create Medical Record**

```bash
POST /api/records
Content-Type: application/json

{
  "recordID": "R001",
  "patientID": "P001",
  "doctorID": "DR001",
  "hospitalID": "HOSP001",
  "recordType": "diagnosis",
  "diagnosis": "Hypertension",
  "treatmentPlan": "Medication",
  "labResults": "BP 140/90",
  "prescription": "Lisinopril 10mg"
}
```

**Get Record**

```bash
GET /api/records/:recordID
```

**Query Records by Patient**

```bash
GET /api/records/patient/:patientID
```

### Insurance Claims

**Submit Claim**

```bash
POST /api/claims
Content-Type: application/json

{
  "claimID": "CLM001",
  "patientID": "P001",
  "submittedBy": "HOSP001",
  "recordIDs": ["R001", "R002"],
  "claimAmount": 5000.00
}
```

**Get Claim**

```bash
GET /api/claims/:claimID
```

**Approve Claim**

```bash
PUT /api/claims/:claimID/approve
Content-Type: application/json

{
  "reviewedBy": "INS001",
  "comments": "Approved for reimbursement"
}
```

**Reject Claim**

```bash
PUT /api/claims/:claimID/reject
Content-Type: application/json

{
  "reviewedBy": "INS001",
  "comments": "Claim denied - insufficient documentation"
}
```

**Query Claims by Patient**

```bash
GET /api/claims/patient/:patientID
```

## Authentication

User context is extracted from request headers or defaults to admin:

- `X-User-ID`: User identifier (optional, defaults to admin-{org})
- `X-Org-ID`: Organization (optional, defaults to Hospital)

Example:

```bash
curl -H "X-User-ID: admin-Hospital" \
     -H "X-Org-ID: Hospital" \
     http://localhost:3000/api/patients/P001
```

## Project Structure

```
backend/
├── config/              # Configuration files
│   ├── connection-profile.json
│   └── fabric-config.js
├── controllers/         # Business logic
│   ├── patientController.js
│   ├── recordController.js
│   └── claimController.js
├── middleware/          # Express middleware
│   ├── auth.js          # Authentication
│   └── errorHandler.js  # Error handling
├── routes/              # API routes
│   ├── patientRoutes.js
│   ├── recordRoutes.js
│   └── claimRoutes.js
├── fabric/              # Fabric integration
│   └── network.js
├── utils/               # Utilities
│   └── logger.js
├── logs/                # Application logs
├── wallet/              # Fabric wallet (generated)
├── server.js            # Express app
├── package.json
├── .env                 # Environment variables
└── README.md
```

## Logging

Application logs are stored in `logs/` directory:

- `logs/error.log` - Error log
- `logs/all.log` - Combined log

Log levels can be configured via `LOG_LEVEL` environment variable:

- `error`
- `warn`
- `info` (default)
- `http`
- `debug`

## Error Handling

API responses follow a standard format:

**Success Response:**

```json
{
  "success": true,
  "message": "Operation successful",
  "data": {
    /* response data */
  }
}
```

**Error Response:**

```json
{
  "success": false,
  "error": {
    "message": "Error description",
    "code": "ERROR_CODE",
    "status": 400
  },
  "timestamp": "2025-02-10T10:30:00.000Z"
}
```

## Troubleshooting

### Connection Issues

- Verify Fabric network is running: `docker ps | grep peer0`
- Check connection-profile.json paths
- Ensure TLS certificates are accessible

### Enrollment Issues

- Run `node import-admin-certs.js` to import admin identities
- Check wallet directory permissions
- Verify CA configuration in connection-profile.json

### Transaction Errors

- Check fabric network logs: `docker logs peer0.hospital.com`
- Verify chaincode is deployed
- Ensure sufficient endorsement

## Development

### Run with auto-reload

```bash
npm run dev
```

### Check enrollment

```bash
node check-enrollment.js
```

### Import admin certs

```bash
node import-admin-certs.js
```

## License

MIT

## Support

For issues or questions, refer to the [MedTwin main README](../README.md)
