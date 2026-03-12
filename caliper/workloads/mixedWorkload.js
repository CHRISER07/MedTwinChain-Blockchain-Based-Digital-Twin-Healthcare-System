'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class MixedWorkload extends WorkloadModuleBase {
    constructor() {
        super();
        this.txIndex = 0;
    }

    async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
        await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);
    }

    async submitTransaction() {
        this.txIndex++;
        
        // Randomly select operation type (30% register, 40% query, 20% record, 10% claim)
        const rand = Math.random() * 100;
        let request;

        if (rand < 30) {
            // Register Patient
            const patientId = `P${20000 + this.txIndex}`;
            request = {
                contractId: 'medtwin',
                contractFunction: 'RegisterPatient',
                contractArguments: [
                    patientId,
                    'Mixed User',
                    '1990-01-01',
                    'Male',
                    '555-0000',
                    `mixed${this.txIndex}@example.com`,
                    'Hospital-Admin'
                ],
                readOnly: false
            };
        } else if (rand < 70) {
            // Query Patient
            const patientId = `P${1000 + (this.txIndex % 100)}`;
            request = {
                contractId: 'medtwin',
                contractFunction: 'GetPatient',
                contractArguments: [patientId],
                readOnly: true
            };
        } else if (rand < 90) {
            // Create Medical Record
            const recordId = `R${30000 + this.txIndex}`;
            const patientId = `P${1000 + (this.txIndex % 100)}`;
            request = {
                contractId: 'medtwin',
                contractFunction: 'CreateMedicalRecord',
                contractArguments: [
                    recordId,
                    patientId,
                    'DR001',
                    'HOSP001',
                    'checkup',
                    'Routine checkup',
                    'Continue monitoring',
                    'All normal',
                    '',
                    'None required'
                ],
                readOnly: false
            };
        } else {
            // Submit Claim
            const claimId = `CLM${40000 + this.txIndex}`;
            const patientId = `P${1000 + (this.txIndex % 100)}`;
            request = {
                contractId: 'medtwin',
                contractFunction: 'SubmitClaim',
                contractArguments: [
                    claimId,
                    patientId,
                    'Hospital-Admin',
                    '["R5000"]',
                    '1500.00'
                ],
                readOnly: false
            };
        }

        await this.sutAdapter.sendRequests(request);
    }

    async cleanupWorkloadModule() {
        // No cleanup needed
    }
}

function createWorkloadModule() {
    return new MixedWorkload();
}

module.exports.createWorkloadModule = createWorkloadModule;
