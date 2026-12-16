const express = require("express");

const router = express.Router();

const requireAuth = require("../middleware/authMiddleware");

const {
    getHealthProfile,
    updateHealthProfile,
} = require("../controllers/recordsController");

// All health-profile routes require Firebase authentication.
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

module.exports = router;