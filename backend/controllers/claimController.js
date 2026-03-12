const fabricNetwork = require('../fabric/network');

class ClaimController {
    // Submit insurance claim
    async submitClaim(req, res) {
        try {
            const {
                claimID,
                patientID,
                submittedBy,
                recordIDs,
                claimAmount
            } = req.body;
            const username = req.user || 'admin-Hospital';

            // Convert recordIDs array to JSON string
            const recordIDsStr = JSON.stringify(recordIDs);

            await fabricNetwork.submitTransaction(
                username,
                'SubmitClaim',
                claimID,
                patientID,
                submittedBy,
                recordIDsStr,
                claimAmount.toString()
            );

            res.status(201).json({
                success: true,
                message: 'Insurance claim submitted successfully',
                claimID
            });
        } catch (error) {
            console.error('Error submitting claim:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }

    // Get claim by ID
    async getClaim(req, res) {
        try {
            const { claimID } = req.params;
            const username = req.user || 'admin-Insurance';

            const claim = await fabricNetwork.evaluateTransaction(
                username,
                'GetClaim',
                claimID
            );

            res.status(200).json({
                success: true,
                data: claim
            });
        } catch (error) {
            console.error('Error getting claim:', error);
            res.status(404).json({
                success: false,
                message: 'Claim not found'
            });
        }
    }

    // Approve claim
    async approveClaim(req, res) {
        try {
            const { claimID } = req.params;
            const { reviewedBy, comments } = req.body;
            const username = req.user || 'admin-Insurance';

            await fabricNetwork.submitTransaction(
                username,
                'ApproveClaim',
                claimID,
                reviewedBy,
                comments
            );

            res.status(200).json({
                success: true,
                message: 'Claim approved successfully'
            });
        } catch (error) {
            console.error('Error approving claim:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }

    // Reject claim
    async rejectClaim(req, res) {
        try {
            const { claimID } = req.params;
            const { reviewedBy, comments } = req.body;
            const username = req.user || 'admin-Insurance';

            await fabricNetwork.submitTransaction(
                username,
                'RejectClaim',
                claimID,
                reviewedBy,
                comments
            );

            res.status(200).json({
                success: true,
                message: 'Claim rejected'
            });
        } catch (error) {
            console.error('Error rejecting claim:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }

    // Query claims by patient
    async getClaimsByPatient(req, res) {
        try {
            const { patientID } = req.params;
            const username = req.user || 'admin-Insurance';

            const claims = await fabricNetwork.evaluateTransaction(
                username,
                'QueryClaimsByPatient',
                patientID
            );

            res.status(200).json({
                success: true,
                data: claims || []
            });
        } catch (error) {
            console.error('Error querying patient claims:', error);
            res.status(500).json({
                success: false,
                message: error.message
            });
        }
    }
}

module.exports = new ClaimController();