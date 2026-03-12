const { Wallets } = require('fabric-network');
const FabricCAServices = require('fabric-ca-client');
const fs = require('fs');
const path = require('path');

async function importAdminIdentity(orgName) {
    try {
        // Create wallet
        const walletPath = path.join(process.cwd(), 'wallet');
        const wallet = await Wallets.newFileSystemWallet(walletPath);

        // Check if identity already exists
        const identityLabel = `admin-${orgName}`;
        const identity = await wallet.get(identityLabel);
        if (identity) {
            console.log(`Identity ${identityLabel} already exists in wallet`);
            return;
        }

        // Path to crypto materials
        const orgLower = orgName.toLowerCase();
        const credPath = path.join(__dirname, '..', 'network', 'crypto-config', 
            'peerOrganizations', `${orgLower}.com`, 'users', `Admin@${orgLower}.com`, 'msp');

        // Read certificate
        const certPath = path.join(credPath, 'signcerts', `Admin@${orgLower}.com-cert.pem`);
        const certificate = fs.readFileSync(certPath).toString();

        // Read private key
        const keyPath = path.join(credPath, 'keystore');
        const keyFiles = fs.readdirSync(keyPath);
        const privateKeyPath = path.join(keyPath, keyFiles[0]);
        const privateKey = fs.readFileSync(privateKeyPath).toString();

        // Create identity
        const x509Identity = {
            credentials: {
                certificate,
                privateKey,
            },
            mspId: `${orgName}MSP`,
            type: 'X.509',
        };

        // Import to wallet
        await wallet.put(identityLabel, x509Identity);
        console.log(`✓ Successfully imported ${identityLabel} into wallet`);

    } catch (error) {
        console.error(`Failed to import admin identity for ${orgName}:`, error);
        throw error;
    }
}

async function main() {
    try {
        console.log('========================================');
        console.log('Importing Admin Identities from Crypto Materials');
        console.log('========================================\n');

        await importAdminIdentity('Hospital');
        await importAdminIdentity('Insurance');

        console.log('\n========================================');
        console.log('Admin identities imported successfully!');
        console.log('========================================');
    } catch (error) {
        console.error('Failed to import admin identities:', error);
        process.exit(1);
    }
}

main();
