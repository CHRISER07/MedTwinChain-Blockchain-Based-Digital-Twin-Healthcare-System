const express = require('express');
const router = express.Router();
const claimController = require('../controllers/claimController');
const { body, param } = require('express-validator');
const { asyncHandler, handleValidationErrors } = require('../middleware/errorHandler');

const validateClaimSubmission = [
    body('claimID').notEmpty().withMessage('Claim ID is required'),
    body('patientID').notEmpty().withMessage('Patient ID is required'),
    body('submittedBy').notEmpty().withMessage('Submitted by is required'),
    body('recordIDs').isArray().withMessage('Record IDs must be an array'),
    body('claimAmount').isNumeric().withMessage('Claim amount must be numeric')
];

const validateClaimReview = [
    param('claimID').notEmpty().withMessage('Claim ID is required'),
    body('reviewedBy').notEmpty().withMessage('Reviewed by is required'),
    body('comments').notEmpty().withMessage('Comments are required')
];

router.post('/', validateClaimSubmission, handleValidationErrors, asyncHandler(claimController.submitClaim));
router.get('/:claimID', asyncHandler(claimController.getClaim));
router.put('/:claimID/approve', validateClaimReview, handleValidationErrors, asyncHandler(claimController.approveClaim));
router.put('/:claimID/reject', validateClaimReview, handleValidationErrors, asyncHandler(claimController.rejectClaim));
router.get('/patient/:patientID', asyncHandler(claimController.getClaimsByPatient));

module.exports = router;