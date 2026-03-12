const fabricNetwork = require('../fabric/network');

class RecordController {
    // Create medical record
    async createRecord(req, res) {
        try {
            const {
                recordID,
                patientID,
                doctorID,
                hospitalID,
                recordType,
                diagnosis,
                treatmentPlan,
                labResults,
                imagingHash,
                prescription
            } = req.body;
            const username = req.user || 'admin-Hospital';

            await fabricNetwork.submitTransaction(
                username,
                'CreateMedicalRecord',
                recordID,
                patientID,
                doctorID,
                hospitalID,
                recordType,
                diagnosis,
                treatmentPlan,
                labResults,
                imagingHash || '',
                prescription
            );

            res.status(201).json({
                success: true,
                message: 'Medical record created successfully',
                recordID
            });
        } catch (error) {
            console.error('Error creating medical record:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }

    // Get medical record by ID
    async getRecord(req, res) {
        try {
            const { recordID } = req.params;
            const username = req.user || 'admin-Hospital';

            const record = await fabricNetwork.evaluateTransaction(
                username,
                'GetMedicalRecord',
                recordID
            );

            res.status(200).json({
                success: true,
                data: record
            });
        } catch (error) {
            console.error('Error getting medical record:', error);
            res.status(404).json({
                success: false,
                message: 'Medical record not found'
            });
        }
    }

    // Query records by patient
    async getRecordsByPatient(req, res) {
        try {
            const { patientID } = req.params;
            const username = req.user || 'admin-Hospital';

            const records = await fabricNetwork.evaluateTransaction(
                username,
                'QueryRecordsByPatient',
                patientID
            );

            res.status(200).json({
                success: true,
                data: records || []
            });
        } catch (error) {
            console.error('Error querying patient records:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }
}

module.exports = new RecordController();