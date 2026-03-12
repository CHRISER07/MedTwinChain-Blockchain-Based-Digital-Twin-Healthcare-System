/**
 * Fabric Configuration
 * Centralized configuration for Hyperledger Fabric connectivity
 */

module.exports = {
    // Channel Configuration
    channelName: process.env.FABRIC_CHANNEL || 'healthcare-channel',
    chaincodeName: process.env.FABRIC_CHAINCODE || 'medtwin',
    
    // Connection Profile Path
    connectionProfile: process.env.FABRIC_CONNECTION_PROFILE || 
        '../network/crypto-config/connection-profile.json',
    
    // Wallet Configuration
    walletPath: process.env.FABRIC_WALLET_PATH || './wallet',
    
    // User Credentials
    adminUser: {
        Hospital: 'admin-Hospital',
        Insurance: 'admin-Insurance'
    },
    
    // CA Configuration
    ca: {
        Hospital: {
            url: process.env.CA_HOSPITAL_URL || 'https://localhost:7054',
            caName: 'ca-hospital',
            mspId: 'HospitalMSP'
        },
        Insurance: {
            url: process.env.CA_INSURANCE_URL || 'https://localhost:8054',
            caName: 'ca-insurance',
            mspId: 'InsuranceMSP'
        }
    },
    
    // Orderer Configuration
    orderer: {
        url: process.env.ORDERER_URL || 'grpcs://localhost:7050',
        hostname: 'orderer.example.com'
    },
    
    // Peer Configuration
    peers: {
        Hospital: {
            url: process.env.PEER_HOSPITAL_URL || 'grpcs://localhost:7051',
            hostname: 'peer0.hospital.com',
            mspId: 'HospitalMSP'
        },
        Insurance: {
            url: process.env.PEER_INSURANCE_URL || 'grpcs://localhost:8051',
            hostname: 'peer0.insurance.com',
            mspId: 'InsuranceMSP'
        }
    },
    
    // TLS Configuration
    tls: {
        enabled: process.env.TLS_ENABLED !== 'false',
        verify: process.env.TLS_VERIFY !== 'false'
    },
    
    // Discovery Configuration
    discovery: {
        enabled: process.env.DISCOVERY_ENABLED === 'true',
        asLocalhost: process.env.AS_LOCALHOST !== 'false'
    },
    
    // Transaction Settings
    transaction: {
        timeout: parseInt(process.env.TX_TIMEOUT) || 30000,
        endorseTimeout: parseInt(process.env.ENDORSE_TIMEOUT) || 30000,
        submitTimeout: parseInt(process.env.SUBMIT_TIMEOUT) || 30000
    },
    
    // Logging
    logging: {
        spec: process.env.FABRIC_LOGGING_SPEC || 'INFO'
    }
};
