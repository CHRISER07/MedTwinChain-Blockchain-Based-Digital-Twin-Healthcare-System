const express = require('express');
const router = express.Router();
const patientController = require('../controllers/patientController');
const { body, param, validationResult } = require('express-validator');
const { asyncHandler, handleValidationErrors } = require('../middleware/errorHandler');

// Validation middleware
const validatePatientRegistration = [
    body('patientID').notEmpty().withMessage('Patient ID is required'),
    body('name').notEmpty().withMessage('Name is required'),
    body('dateOfBirth').isISO8601().withMessage('Valid date of birth is required'),
    body('gender').isIn(['Male', 'Female', 'Other']).withMessage('Valid gender is required'),
    body('phone').notEmpty().withMessage('Phone is required'),
    body('email').isEmail().withMessage('Valid email is required'),
    body('registeredBy').notEmpty().withMessage('Registered by is required')
];

const validatePatientUpdate = [
    param('patientID').notEmpty().withMessage('Patient ID is required'),
    body('name').notEmpty().withMessage('Name is required'),
    body('phone').notEmpty().withMessage('Phone is required'),
    body('email').isEmail().withMessage('Valid email is required')
];

const validatePatientAccess = [
    param('patientID').notEmpty().withMessage('Patient ID is required'),
    body('providerID').notEmpty().withMessage('Provider ID is required')
];

// Routes
router.post('/register', validatePatientRegistration, handleValidationErrors, asyncHandler(patientController.registerPatient));
router.get('/:patientID', asyncHandler(patientController.getPatient));
router.put('/:patientID', validatePatientUpdate, handleValidationErrors, asyncHandler(patientController.updatePatient));
router.post('/:patientID/grant-access', validatePatientAccess, handleValidationErrors, asyncHandler(patientController.grantAccess));
router.post('/:patientID/revoke-access', validatePatientAccess, handleValidationErrors, asyncHandler(patientController.revokeAccess));

module.exports = router;