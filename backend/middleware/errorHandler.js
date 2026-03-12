/**
 * Error Handler Middleware
 * Centralized error handling for the API
 */

const logger = require('../utils/logger');

/**
 * Format error response
 */
const formatErrorResponse = (error, statusCode) => {
    return {
        success: false,
        error: {
            message: error.message || 'Unknown error occurred',
            code: error.code || 'UNKNOWN_ERROR',
            status: statusCode
        },
        timestamp: new Date().toISOString()
    };
};

/**
 * Global error handler middleware
 */
const errorHandler = (err, req, res, next) => {
    let statusCode = err.statusCode || 500;
    let message = err.message || 'Internal Server Error';
    
    // Log error
    logger.error(`[${req.method}] ${req.path}`, {
        error: err.message,
        stack: err.stack,
        statusCode
    });
    
    // Specific error handling
    if (err.name === 'SyntaxError') {
        statusCode = 400;
        message = 'Invalid JSON in request body';
    } else if (err.name === 'ValidationError') {
        statusCode = 400;
        message = err.message || 'Validation failed';
    } else if (err.name === 'FabricError') {
        statusCode = 500;
        message = `Blockchain error: ${err.message}`;
    } else if (err.name === 'TimeoutError') {
        statusCode = 504;
        message = 'Request timeout';
    } else if (err.name === 'ConnectionError') {
        statusCode = 503;
        message = 'Service unavailable';
    } else if (err.code === 'ENOENT') {
        statusCode = 404;
        message = 'Resource not found';
    }
    
    // Send error response
    res.status(statusCode).json(formatErrorResponse(err, statusCode));
};

/**
 * Async error handler wrapper
 * Wraps async route handlers to catch errors
 */
const asyncHandler = (fn) => (req, res, next) => {
    Promise.resolve(fn(req, res, next)).catch(next);
};

/**
 * 404 Not Found handler
 */
const notFoundHandler = (req, res) => {
    logger.warn(`Route not found: [${req.method}] ${req.path}`);
    
    res.status(404).json(formatErrorResponse(
        {
            message: `Route [${req.method}] ${req.path} not found`,
            code: 'ROUTE_NOT_FOUND'
        },
        404
    ));
};

/**
 * Validation error formatter
 */
const validationErrorFormatter = (errors) => {
    const formatted = {};
    
    errors.array().forEach(error => {
        if (error.param) {
            formatted[error.param] = error.msg;
        } else {
            formatted[error.path || 'unknown'] = error.msg;
        }
    });
    
    return formatted;
};

/**
 * Handle validation errors
 */
const handleValidationErrors = (req, res, next) => {
    const { validationResult } = require('express-validator');
    const errors = validationResult(req);
    
    if (!errors.isEmpty()) {
        logger.warn('Validation error', validationErrorFormatter(errors));
        
        return res.status(400).json({
            success: false,
            message: 'Validation failed',
            errors: validationErrorFormatter(errors)
        });
    }
    
    next();
};

module.exports = {
    errorHandler,
    asyncHandler,
    notFoundHandler,
    handleValidationErrors,
    formatErrorResponse,
    validationErrorFormatter
};
