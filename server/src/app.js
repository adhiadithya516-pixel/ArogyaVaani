require("dotenv").config();

const express = require("express");
const cors = require("cors");

// Import route modules
const healthRoutes = require("./routes/healthRoutes");
const authRoutes = require("./routes/authRoutes");
const reportRoutes = require("./routes/reportRoutes");
const storageRoutes = require("./routes/storageRoutes");
const recordsRoutes = require("./routes/recordsRoutes");

const app = express();

// Global middleware
app.use(cors());
app.use(express.json({ limit: "10mb" }));

// API routes
app.use("/api/health", healthRoutes);
app.use("/api/auth", authRoutes);
app.use("/api/reports", reportRoutes);
app.use("/api/storage", storageRoutes);
app.use("/api/records", recordsRoutes);

// Root endpoint
app.get("/", (req, res) => {
    res.status(200).json({
        success: true,
        message: "ArogyaVani API is running",
    });
});

// Handle unknown routes
app.use((req, res) => {
    res.status(404).json({
        success: false,
        error: {
            code: "ROUTE_NOT_FOUND",
            message: "The requested API endpoint does not exist.",
        },
    });
});

// Global error handler
app.use((error, req, res, next) => {
    console.error("Unhandled application error:", error.message);

    if (res.headersSent) {
        return next(error);
    }

    res.status(error.status || 500).json({
        success: false,
        error: {
            code: "INTERNAL_SERVER_ERROR",
            message: "An unexpected server error occurred.",
        },
    });
});

module.exports = app;