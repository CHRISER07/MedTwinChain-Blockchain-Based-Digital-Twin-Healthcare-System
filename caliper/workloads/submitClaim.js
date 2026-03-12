'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class SubmitClaimWorkload extends WorkloadModuleBase {
    constructor() {
        super();
        this.txIndex = 0;
        this.startId = 0;
        this.patientStartId = 0;
    }

    async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
        await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);

        this.startId = roundArguments.startId || 7000;
        this.patientStartId = roundArguments.patientStartId || 1000;
    }

    async submitTransaction() {
        this.txIndex++;
        const claimId = `CLM${this.startId + this.txIndex}`;
        const patientId = `P${this.patientStartId + (this.txIndex % 100)}`;
        const recordId = `R${5000 + (this.txIndex % 100)}`;
        const amount = (Math.random() * 10000 + 500).toFixed(2);

        const request = {
            contractId: 'medtwin',
            contractFunction: 'SubmitClaim',
            contractArguments: [
                claimId,
                patientId,
                'Hospital-Admin',
                `["${recordId}"]`,
                amount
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
    return new SubmitClaimWorkload();
}

module.exports.createWorkloadModule = createWorkloadModule;
