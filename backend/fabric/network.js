const { Gateway, Wallets } = require('fabric-network');
const FabricCAServices = require('fabric-ca-client');
const path = require('path');
const fs = require('fs');
const logger = require('../utils/logger');

class FabricNetwork {
    constructor() {
        this.channelName = 'healthcare-channel';
        this.chaincodeName = 'medtwin';
        this.connectionProfile = null;
        this.wallet = null;
        this.gateway = null;
    }

    async initialize() {
        try {
            // Load connection profile
            const ccpPath = path.resolve(__dirname, '..', 'config', 'connection-profile.json');
            const ccpJSON = fs.readFileSync(ccpPath, 'utf8');
            this.connectionProfile = JSON.parse(ccpJSON);

            // Create wallet
            const walletPath = path.join(process.cwd(), 'wallet');
            this.wallet = await Wallets.newFileSystemWallet(walletPath);

            logger.info('✓ Fabric Network initialized');
        } catch (error) {
            logger.error('Failed to initialize Fabric Network:', error);
            throw error;
        }
    }

    async enrollAdmin(orgName = 'Hospital') {
        try {
            const caInfo = this.connectionProfile.certificateAuthorities[`ca-${orgName.toLowerCase()}`];
            const caTLSCACerts = fs.readFileSync(path.resolve(__dirname, '..', caInfo.tlsCACerts.path), 'utf8');
            const ca = new FabricCAServices(caInfo.url, { trustedRoots: caTLSCACerts, verify: false }, caInfo.caName);

            const identity = await this.wallet.get(`admin-${orgName}`);
            if (identity) {
                logger.info(`An identity for admin-${orgName} already exists in the wallet`);
                return;
            }

            const enrollment = await ca.enroll({ enrollmentID: 'admin', enrollmentSecret: 'adminpw' });
            const x509Identity = {
                credentials: {
                    certificate: enrollment.certificate,
                    privateKey: enrollment.key.toBytes(),
                },
                mspId: `${orgName}MSP`,
                type: 'X.509',
            };

            await this.wallet.put(`admin-${orgName}`, x509Identity);
            logger.info(`✓ Successfully enrolled admin-${orgName} and imported into wallet`);
        } catch (error) {
            logger.error(`Failed to enroll admin-${orgName}:`, error);
            throw error;
        }
    }

    async registerUser(username, orgName = 'Hospital') {
        try {
            const identity = await this.wallet.get(username);
            if (identity) {
                logger.info(`An identity for ${username} already exists in the wallet`);
                return;
            }

            const adminIdentity = await this.wallet.get(`admin-${orgName}`);
            if (!adminIdentity) {
                logger.warn(`Admin identity does not exist. Run enrollAdmin first.`);
                return;
            }

            const provider = this.wallet.getProviderRegistry().getProvider(adminIdentity.type);
            const adminUser = await provider.getUserContext(adminIdentity, `admin-${orgName}`);

            const caInfo = this.connectionProfile.certificateAuthorities[`ca-${orgName.toLowerCase()}`];
            const caTLSCACerts = fs.readFileSync(path.resolve(__dirname, '..', caInfo.tlsCACerts.path), 'utf8');
            const ca = new FabricCAServices(caInfo.url, { trustedRoots: caTLSCACerts, verify: false }, caInfo.caName);

            const secret = await ca.register({
                affiliation: `${orgName.toLowerCase()}.department1`,
                enrollmentID: username,
                role: 'client'
            }, adminUser);

            const enrollment = await ca.enroll({
                enrollmentID: username,
                enrollmentSecret: secret
            });

            const x509Identity = {
                credentials: {
                    certificate: enrollment.certificate,
                    privateKey: enrollment.key.toBytes(),
                },
                mspId: `${orgName}MSP`,
                type: 'X.509',
            };

            await this.wallet.put(username, x509Identity);
            logger.info(`✓ Successfully registered and enrolled user ${username}`);
        } catch (error) {
            logger.error(`Failed to register user ${username}:`, error);
            throw error;
        }
    }

    async connect(username) {
        try {
            this.gateway = new Gateway();
            
            await this.gateway.connect(this.connectionProfile, {
                wallet: this.wallet,
                identity: username,
                discovery: { 
                    enabled: false,  // Disable discovery to avoid access denied error
                    asLocalhost: true 
                }
            });

            const network = await this.gateway.getNetwork(this.channelName);
            const contract = network.getContract(this.chaincodeName);

            logger.debug(`Connected to network as ${username}`);
            return { network, contract };
        } catch (error) {
            logger.error('Failed to connect to gateway:', error);
            throw error;
        }
    }

    async disconnect() {
        if (this.gateway) {
            await this.gateway.disconnect();
            this.gateway = null;
            logger.debug('Disconnected from gateway');
        }
    }

    async submitTransaction(username, functionName, ...args) {
        try {
            logger.transaction('submitTransaction', { username, functionName, argsCount: args.length });
            const { contract } = await this.connect(username);
            const result = await contract.submitTransaction(functionName, ...args);
            await this.disconnect();
            
            logger.transaction('submitTransaction_success', { functionName, resultLength: result.toString().length });
            return result.toString() ? JSON.parse(result.toString()) : null;
        } catch (error) {
            await this.disconnect();
            logger.transactionError('submitTransaction', error, { functionName, username });
            throw error;
        }
    }

    async evaluateTransaction(username, functionName, ...args) {
        try {
            logger.transaction('evaluateTransaction', { username, functionName, argsCount: args.length });
            const { contract } = await this.connect(username);
            const result = await contract.evaluateTransaction(functionName, ...args);
            await this.disconnect();
            
            logger.transaction('evaluateTransaction_success', { functionName, resultLength: result.toString().length });
            return result.toString() ? JSON.parse(result.toString()) : null;
        } catch (error) {
            await this.disconnect();
            logger.transactionError('evaluateTransaction', error, { functionName, username });
            throw error;
        }
    }
}

module.exports = new FabricNetwork();