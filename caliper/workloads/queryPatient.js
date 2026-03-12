'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class QueryPatientWorkload extends WorkloadModuleBase {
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
    }

    async submitTransaction() {
        this.txIndex++;
        const patientId = `P${this.startId + (this.txIndex % (this.endId - this.startId))}`;

        const request = {
            contractId: 'medtwin',
            contractFunction: 'GetPatient',
            contractArguments: [patientId],
            readOnly: true
        };

        await this.sutAdapter.sendRequests(request);
    }

    async cleanupWorkloadModule() {
        // No cleanup needed
    }
}

function createWorkloadModule() {
    return new QueryPatientWorkload();
}

module.exports.createWorkloadModule = createWorkloadModule;
