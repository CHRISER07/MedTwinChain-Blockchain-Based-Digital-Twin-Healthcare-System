'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class RegisterPatientWorkload extends WorkloadModuleBase {
    constructor() {
        super();
        this.txIndex = 0;
        this.startId = 0;
        this.endId = 0;
    }

    async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
        await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);

        this.startId = roundArguments.startId || 1000;
        this.endId = roundArguments.endId || 2000;
        
        // Distribute patient IDs among workers
        const range = this.endId - this.startId;
        const idsPerWorker = Math.floor(range / totalWorkers);
        this.workerStartId = this.startId + (workerIndex * idsPerWorker);
        this.workerEndId = this.workerStartId + idsPerWorker;
    }

    async submitTransaction() {
        this.txIndex++;
        const patientId = `P${this.workerStartId + (this.txIndex % (this.workerEndId - this.workerStartId))}`;
        
        // Generate random patient data
        const names = ['John Doe', 'Jane Smith', 'Robert Johnson', 'Emily Davis', 'Michael Wilson'];
        const genders = ['Male', 'Female'];
        const name = names[Math.floor(Math.random() * names.length)];
        const gender = genders[Math.floor(Math.random() * genders.length)];
        const year = 1950 + Math.floor(Math.random() * 50);
        const month = String(Math.floor(Math.random() * 12) + 1).padStart(2, '0');
        const day = String(Math.floor(Math.random() * 28) + 1).padStart(2, '0');
        const dob = `${year}-${month}-${day}`;
        const phone = `555-${String(Math.floor(Math.random() * 10000)).padStart(4, '0')}`;
        const email = `patient${this.txIndex}@example.com`;

        const request = {
            contractId: 'medtwin',
            contractFunction: 'RegisterPatient',
            contractArguments: [
                patientId,
                name,
                dob,
                gender,
                phone,
                email,
                'Hospital-Admin'
            ],
            readOnly: false
        };

        await this.sutAdapter.sendRequests(request);
    }

    async cleanupWorkloadModule() {
        // No cleanup needed
    }
}

function createWorkloadModule() {
    return new RegisterPatientWorkload();
}

module.exports.createWorkloadModule = createWorkloadModule;
