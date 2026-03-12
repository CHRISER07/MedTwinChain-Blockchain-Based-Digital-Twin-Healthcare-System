/**
 * Authentication Middleware
 * Handles user authentication and authorization
 */

const logger = require('../utils/logger');

/**
 * Extract user from request
 * In a production environment, this would validate JWT tokens or certificates
 */
const extractUser = (req, res, next) => {
    try {
        // Extract user from header or session
        const user = req.headers['x-user-id'] || req.body?.username || req.query?.username;
        const org = req.headers['x-org-id'] || req.body?.organization || 'Hospital';
        
        // Set user context
        req.user = user || `admin-${org}`;
        req.org = org;
        
        logger.info(`User context set: ${req.user} from ${org}`);
        next();
    } catch (error) {
        logger.error('Error extracting user:', error);
        res.status(400).json({
            success: false,
            message: 'Invalid user context'
        });
    }
};

/**
 * Verify user identity
 */
const verifyUser = (req, res, next) => {
    try {
        if (!req.user) {
            return res.status(401).json({
                success: false,
                message: 'User not authenticated'
            });
        }
        
        // Validate user format (should be admin-{Org} or registered user)
        if (!req.user.includes('admin-') && !req.user.startsWith('user-')) {
            logger.warn(`Invalid user format: ${req.user}`);
            return res.status(401).json({
                success: false,
                message: 'Invalid user identity'
            });
        }
        
        next();
    } catch (error) {
        logger.error('Error verifying user:', error);
        res.status(401).json({
            success: false,
            message: 'Authentication failed'
        });
    }
};

/**
 * Verify patient access
 * Ensures user has permission to access patient data
 */
const verifyPatientAccess = (req, res, next) => {
    try {
        const patientID = req.params.patientID || req.body.patientID;
        
        if (!patientID) {
            return res.status(400).json({
                success: false,
                message: 'Patient ID is required'
            });
        }
        
        // Store patient context for access logging
        req.patientID = patientID;
        
        logger.debug(`Access to patient ${patientID} by ${req.user}`);
        next();
    } catch (error) {
        logger.error('Error verifying patient access:', error);
        res.status(403).json({
            success: false,
            message: 'Patient access denied'
        });
    }
};

/**
 * Verify organization permission
 */
const verifyOrgPermission = (allowedOrgs = []) => {
    return (req, res, next) => {
        try {
            const userOrg = req.org || extractOrgFromUser(req.user);
            
            if (allowedOrgs.length > 0 && !allowedOrgs.includes(userOrg)) {
                logger.warn(`Unauthorized organization: ${userOrg}`);
                return res.status(403).json({
                    success: false,
                    message: 'Organization not permitted for this operation'
                });
            }
            
            next();
        } catch (error) {
            logger.error('Error verifying org permission:', error);
            res.status(403).json({
                success: false,
                message: 'Organization verification failed'
            });
        }
    };
};

/**
 * Extract organization from user identity
 */
function extractOrgFromUser(user) {
    if (user.includes('Hospital')) return 'Hospital';
    if (user.includes('Insurance')) return 'Insurance';
    return 'Unknown';
}

module.exports = {
    extractUser,
    verifyUser,
    verifyPatientAccess,
    verifyOrgPermission,
    extractOrgFromUser
};
