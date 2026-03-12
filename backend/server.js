const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
require('dotenv').config();

const fabricNetwork = require('./fabric/network');
const logger = require('./utils/logger');
const { extractUser, verifyUser } = require('./middleware/auth');
const { errorHandler, asyncHandler, notFoundHandler, handleValidationErrors } = require('./middleware/errorHandler');
const patientRoutes = require('./routes/patientRoutes');
const recordRoutes = require('./routes/recordRoutes');
const claimRoutes = require('./routes/claimRoutes');

const app = express();
const PORT = process.env.PORT || 3000;

// Create custom morgan token for logging
morgan.token('user', (req) => req.user || 'anonymous');

// Middleware
app.use(helmet());
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(morgan(':user :method :url :status :response-time ms'));
app.use(extractUser);
app.use(verifyUser);
app.use(handleValidationErrors);

// Health check
app.get('/health', (req, res) => {
    res.status(200).json({ status: 'OK', message: 'MedTwin API is running' });
});

// API Routes
app.use('/api/patients', patientRoutes);
app.use('/api/records', recordRoutes);
app.use('/api/claims', claimRoutes);

// Error handling middleware
app.use(notFoundHandler);
app.use(errorHandler);

// Initialize Fabric Network and start server
async function startServer() {
    try {
        logger.info('🚀 Initializing MedTwin Backend API...');
        
        // Initialize Fabric Network
        await fabricNetwork.initialize();
        
        // Enroll admin users for both organizations
        logger.info('📝 Enrolling admin users...');
        await fabricNetwork.enrollAdmin('Hospital');
        await fabricNetwork.enrollAdmin('Insurance');
        
        // Start Express server
        app.listen(PORT, () => {
            logger.info(`✅ MedTwin API server running on port ${PORT}`);
            logger.info(`📡 Health check: http://localhost:${PORT}/health`);
            logger.info(`📚 API Base URL: http://localhost:${PORT}/api`);
        });
    } catch (error) {
        logger.error('❌ Failed to start server:', error);
        process.exit(1);
    }
}

// Handle graceful shutdown
process.on('SIGINT', async () => {
    logger.info('🛑 Shutting down gracefully...');
    await fabricNetwork.disconnect();
    process.exit(0);
});

startServer();

module.exports = app;