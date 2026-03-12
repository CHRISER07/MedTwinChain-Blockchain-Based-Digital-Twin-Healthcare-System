/**
 * Logger Utility
 * Centralized logging for the application
 */

const winston = require('winston');
const path = require('path');

// Define log levels
const levels = {
    error: 0,
    warn: 1,
    info: 2,
    http: 3,
    debug: 4,
};

// Define colors for console output
const colors = {
    error: 'red',
    warn: 'yellow',
    info: 'green',
    http: 'magenta',
    debug: 'white',
};

winston.addColors(colors);

// Define log format
const format = winston.format.combine(
    winston.format.timestamp({ format: 'YYYY-MM-DD HH:mm:ss:ms' }),
    winston.format.colorize({ all: true }),
    winston.format.printf((info) => {
        const { timestamp, level, message, ...args } = info;
        
        const ts = timestamp.slice(0, 19).replace('T', ' ');
        return `${ts} [${level}]: ${message} ${Object.keys(args).length ? JSON.stringify(args, null, 2) : ''}`;
    })
);

// Define transports (output destinations)
const transports = [
    // Console transport
    new winston.transports.Console(),
    
    // Error log file
    new winston.transports.File({
        filename: path.join(__dirname, '../logs/error.log'),
        level: 'error',
        format: winston.format.uncolorize()
    }),
    
    // Combined log file
    new winston.transports.File({
        filename: path.join(__dirname, '../logs/all.log'),
        format: winston.format.uncolorize()
    }),
];

// Create logger instance
const logger = winston.createLogger({
    level: process.env.LOG_LEVEL || 'debug',
    levels,
    format,
    transports,
    defaultMeta: { service: 'medtwin-backend' },
});

/**
 * HTTP request logger (for morgan integration)
 */
logger.http = (message, meta = {}) => {
    logger.log('http', message, meta);
};

/**
 * Structured logging for blockchain transactions
 */
logger.transaction = (action, details = {}) => {
    logger.info(`[TRANSACTION] ${action}`, details);
};

/**
 * Structured logging for access control events
 */
logger.access = (user, action, resource, details = {}) => {
    logger.info(`[ACCESS] ${user} - ${action} - ${resource}`, details);
};

/**
 * Structured logging for errors
 */
logger.transactionError = (action, error, details = {}) => {
    logger.error(`[TRANSACTION_ERROR] ${action}`, {
        message: error.message,
        code: error.code,
        ...details
    });
};

/**
 * Development mode logger for debugging
 */
if (process.env.NODE_ENV === 'development') {
    logger.debug('Logger initialized in development mode');
}

module.exports = logger;
