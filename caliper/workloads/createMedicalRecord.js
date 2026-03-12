'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');

class CreateMedicalRecordWorkload extends WorkloadModuleBase {
    constructor() {
        super();
        this.txIndex = 0;
        this.startId = 0;
        this.patientStartId = 0;
    }

    async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
        await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);

        this.startId = roundArguments.startId || 5000;
        this.patientStartId = roundArguments.patientStartId || 1000;
    }

    async submitTransaction() {
        this.txIndex++;
        const recordId = `R${this.startId + this.txIndex}`;
        const patientId = `P${this.patientStartId + (this.txIndex % 100)}`;
        
        const diagnoses = ['Hypertension', 'Diabetes Type 2', 'Asthma', 'Arthritis', 'Migraine'];
        const treatments = ['Medication', 'Physical Therapy', 'Lifestyle Changes', 'Surgery', 'Monitoring'];
        
        const diagnosis = diagnoses[Math.floor(Math.random() * diagnoses.length)];
        const treatment = treatments[Math.floor(Math.random() * treatments.length)];

        const request = {
            contractId: 'medtwin',
            contractFunction: 'CreateMedicalRecord',
            contractArguments: [
                recordId,
                patientId,
                `DR${Math.floor(Math.random() * 100)}`,
                `HOSP${Math.floor(Math.random() * 10)}`,
                'diagnosis',
                diagnosis,
                treatment,
                'Normal range',
                '',
                `Prescription for ${diagnosis}`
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
    return new CreateMedicalRecordWorkload();
}

module.exports.createWorkloadModule = createWorkloadModule;
