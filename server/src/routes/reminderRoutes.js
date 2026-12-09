
const express = require("express");
const requireAuth = require("../middleware/authMiddleware");

const {
  createReminder,
  getReminders,
  getTodayReminders,
  getMedicationLogs,
  updateReminder,
  deleteReminder,
  logMedication,
} = require("../controllers/reminderController");

const router = express.Router();

// All reminder routes require authentication
router.use(requireAuth);

// GET all reminders
router.get("/", getReminders);

// CREATE a reminder
router.post("/", createReminder);

// UPDATE a reminder
router.put("/:id", updateReminder);

// DELETE a reminder
router.delete("/:id", deleteReminder);

// LOG MEDICATION ADHERENCE
router.post("/:id/logs", logMedication);

// GET TODAY'S ACTIVE MEDICATION REMINDERS
router.get("/today", getTodayReminders);

// GET MEDICATION ADHERENCE LOGS
router.get("/logs", getMedicationLogs);

module.exports = router;
