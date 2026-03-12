const express = require('express');
const router = express.Router();
const recordController = require('../controllers/recordController');
const { body, param } = require('express-validator');
const { asyncHandler, handleValidationErrors } = require('../middleware/errorHandler');

const validateRecordCreation = [
    body('recordID').notEmpty().withMessage('Record ID is required'),
    body('patientID').notEmpty().withMessage('Patient ID is required'),
    body('doctorID').notEmpty().withMessage('Doctor ID is required'),
    body('hospitalID').notEmpty().withMessage('Hospital ID is required'),
    body('recordType').isIn(['diagnosis', 'lab', 'imaging', 'prescription']).withMessage('Valid record type is required'),
    body('diagnosis').notEmpty().withMessage('Diagnosis is required'),
    body('treatmentPlan').notEmpty().withMessage('Treatment plan is required')
];

router.post('/', validateRecordCreation, handleValidationErrors, asyncHandler(recordController.createRecord));
router.get('/:recordID', asyncHandler(recordController.getRecord));
router.get('/patient/:patientID', asyncHandler(recordController.getRecordsByPatient));

module.exports = router;