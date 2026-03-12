'use strict';

const { WorkloadModuleBase } = require('@hyperledger/caliper-core');
const fs = require('fs');

class ImportDataWorkload extends WorkloadModuleBase {
    constructor() {
        super();
        this.data = [];
        this.index = 0;
    }

    async initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext) {
        await super.initializeWorkloadModule(workerIndex, totalWorkers, roundIndex, roundArguments, sutAdapter, sutContext);

        // load JSON dataset specified in config
        const file = roundArguments.dataFile;
        if (!file) {
            throw new Error('dataFile argument is required');
        }
        const content = fs.readFileSync(file, 'utf8');
        this.data = JSON.parse(content);

        // determine slice for this worker if dataset is large
        const perWorker = Math.ceil(this.data.length / totalWorkers);
        const start = workerIndex * perWorker;
        const end = Math.min(start + perWorker, this.data.length);
        this.data = this.data.slice(start, end);
    }

    async submitTransaction() {
        if (this.data.length === 0) {
            return;
        }
        const record = this.data[this.index % this.data.length];
        this.index++;

        // decide which chaincode function based on record type or presence of fields
        let fn;
        let args = [];
        if (record.name && record.dateOfBirth) {
            // patient
            fn = 'RegisterPatient';
            args = [record.patientID, record.name, record.dateOfBirth, record.gender || '', record.phone || '', record.email || '', record.registeredBy || ''];
        } else if (record.recordID) {
            fn = 'CreateMedicalRecord';
            args = [record.recordID, record.patientID, record.doctorID || '', record.hospitalID || '', record.recordType || '', record.diagnosis || '', record.treatmentPlan || '', record.labResults || '', record.imagingHash || '', record.prescription || ''];
        } else if (record.claimID) {
            fn = 'SubmitClaim';
            args = [record.claimID, record.patientID, record.submittedBy || '', JSON.stringify(record.recordIDs || []), record.claimAmount ? record.claimAmount.toString() : '0'];
        } else if (record.twinID) {
            fn = 'CreateDigitalTwin';
            args = [record.twinID, record.patientID, record.modelVersion || '', record.simulationHash || '', record.aiMetadata || '', record.updatedBy || '', JSON.stringify(record.riskPredictions || {})];
        } else {
            // unknown record type
            return;
        }

        const request = {
            contractId: 'medtwin',
            contractFunction: fn,
            contractArguments: args,
            readOnly: false
        };
        await this.sutAdapter.sendRequests(request);
    }
}

function createWorkloadModule() {
    return new ImportDataWorkload();
}

module.exports.createWorkloadModule = createWorkloadModule;
