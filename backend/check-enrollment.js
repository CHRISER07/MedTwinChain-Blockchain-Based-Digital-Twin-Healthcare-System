const { Wallets } = require('fabric-network');
const path = require('path');

async function checkEnrollment() {
    try {
        const walletPath = path.join(process.cwd(), 'wallet');
        const wallet = await Wallets.newFileSystemWallet(walletPath);
        
        console.log('Checking wallet contents...\n');
        
        // Check Hospital admin
        const hospitalAdmin = await wallet.get('admin-Hospital');
        if (hospitalAdmin) {
            console.log('✓ admin-Hospital found');
            console.log('  MSP ID:', hospitalAdmin.mspId);
            console.log('  Type:', hospitalAdmin.type);
        } else {
            console.log('✗ admin-Hospital NOT found');
        }
        
        // Check Insurance admin
        const insuranceAdmin = await wallet.get('admin-Insurance');
        if (insuranceAdmin) {
            console.log('\n✓ admin-Insurance found');
            console.log('  MSP ID:', insuranceAdmin.mspId);
            console.log('  Type:', insuranceAdmin.type);
        } else {
            console.log('\n✗ admin-Insurance NOT found');
        }
        
        console.log('\n===================');
        console.log('Wallet check complete');
        console.log('===================\n');
        
    } catch (error) {
        console.error('Error checking wallet:', error);
    }
}

checkEnrollment();
