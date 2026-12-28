const express = require("express");

const router = express.Router();

const requireAuth = require("../middleware/authMiddleware");

const {
    getHealthProfile,
    updateHealthProfile,
} = require("../controllers/recordsController");

const {
    getMedicalRecords,
    createMedicalRecord,
    uploadMedicalDocument,
    deleteMedicalRecord,
} = require("../controllers/medicalRecordsController");

const {
    uploadSingleDocument,
} = require("../middleware/storageUploadMiddleware");
// ==========================================
// HEALTH PROFILE ROUTES
// ==========================================

router.get(
    "/profile",
    requireAuth,
    getHealthProfile
);

router.put(
    "/profile",
    requireAuth,
    updateHealthProfile
);

// ==========================================
// MEDICAL RECORD ROUTES
// ==========================================

router.get(
    "/",
    requireAuth,
    getMedicalRecords
);

router.post(
    "/",
    requireAuth,
    createMedicalRecord
);

// ==========================================
// MEDICAL DOCUMENT UPLOAD
// ==========================================

// The existing middleware accepts "file".
// We will update it to support "document" separately.
router.post(
    "/documents",
    requireAuth,
    uploadSingleDocument,
    uploadMedicalDocument
);

// ==========================================
// DELETE MEDICAL RECORD
// ==========================================

router.delete(
    "/:id",
    requireAuth,
    deleteMedicalRecord
);

module.exports = router;