const fabricNetwork = require('../fabric/network');

class PatientController {
    // Register a new patient
    async registerPatient(req, res) {
        try {
            const { patientID, name, dateOfBirth, gender, phone, email, registeredBy } = req.body;
            const username = req.user || 'admin-Hospital';

            await fabricNetwork.submitTransaction(
                username,
                'RegisterPatient',
                patientID,
                name,
                dateOfBirth,
                gender,
                phone,
                email,
                registeredBy
            );

            res.status(201).json({
                success: true,
                message: 'Patient registered successfully',
                patientID
            });
        } catch (error) {
            console.error('Error registering patient:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }

    // Get patient by ID
    async getPatient(req, res) {
        try {
            const { patientID } = req.params;
            const username = req.user || 'admin-Hospital';

            const patient = await fabricNetwork.evaluateTransaction(
                username,
                'GetPatient',
                patientID
            );

            res.status(200).json({
                success: true,
                data: patient
            });
        } catch (error) {
            console.error('Error getting patient:', error);
            res.status(404).json({
                success: false,
                message: 'Patient not found'
            });
        }
    }

    // Update patient information
    async updatePatient(req, res) {
        try {
            const { patientID } = req.params;
            const { name, phone, email } = req.body;
            const username = req.user || 'admin-Hospital';

            await fabricNetwork.submitTransaction(
                username,
                'UpdatePatient',
                patientID,
                name,
                phone,
                email
            );

            res.status(200).json({
                success: true,
                message: 'Patient updated successfully'
            });
        } catch (error) {
            console.error('Error updating patient:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }

    // Grant access to provider
    async grantAccess(req, res) {
        try {
            const { patientID } = req.params;
            const { providerID } = req.body;
            const username = req.user || 'admin-Hospital';

            await fabricNetwork.submitTransaction(
                username,
                'GrantAccess',
                patientID,
                providerID
            );

            res.status(200).json({
                success: true,
                message: 'Access granted successfully'
            });
        } catch (error) {
            console.error('Error granting access:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }

    // Revoke access from provider
    async revokeAccess(req, res) {
        try {
            const { patientID } = req.params;
            const { providerID } = req.body;
            const username = req.user || 'admin-Hospital';

            await fabricNetwork.submitTransaction(
                username,
                'RevokeAccess',
                patientID,
                providerID
            );

            res.status(200).json({
                success: true,
                message: 'Access revoked successfully'
            });
        } catch (error) {
            console.error('Error revoking access:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }
}

module.exports = new PatientController();