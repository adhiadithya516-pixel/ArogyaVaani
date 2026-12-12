const express = require("express");
const requireAuth = require("../middleware/authMiddleware");
const { uploadSingleMedicineImage } = require("../middleware/uploadMiddleware");
const { createMedicineController } = require("../controllers/medicineController");

function createMedicineRouter(options = {}) {
  const router = express.Router();
  const controller = createMedicineController(options);

  // Keep auth first so unauthenticated requests are rejected before parsing uploads.
  router.post(
    "/identify",
    requireAuth,
    uploadSingleMedicineImage,
    controller.identifyMedicine,
  );
  router.get("/history", requireAuth, controller.getMedicineHistory);

  return router;
}

module.exports = createMedicineRouter();
module.exports.createMedicineRouter = createMedicineRouter;
