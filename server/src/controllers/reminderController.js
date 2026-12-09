
const { adminDb } = require("../services/firebaseAdmin");

// CREATE MEDICATION REMINDER
const createReminder = async (req, res) => {
  const {
    medicineName,
    dosage,
    frequency,
    times,
    startDate,
    endDate,
    instructions,
  } = req.body;

  // Validate required fields
  if (
    typeof medicineName !== "string" ||
    !medicineName.trim() ||
    typeof dosage !== "string" ||
    !dosage.trim() ||
    typeof frequency !== "string" ||
    !frequency.trim() ||
    !Array.isArray(times) ||
    times.length === 0 ||
    typeof startDate !== "string" ||
    !startDate.trim()
  ) {
    return res.status(400).json({
      success: false,
      error: {
        code: "VALIDATION_ERROR",
        message:
          "Medicine name, dosage, frequency, times, and start date are required.",
      },
    });
  }

  const allowedFrequencies = [
    "once_daily",
    "twice_daily",
    "thrice_daily",
    "custom",
  ];

  if (!allowedFrequencies.includes(frequency)) {
    return res.status(400).json({
      success: false,
      error: {
        code: "INVALID_FREQUENCY",
        message: "Please provide a valid medication frequency.",
      },
    });
  }

  // Validate time format (HH:mm)
  const validTimes =
  times.every(
    (time) =>
      typeof time === "string" &&
      /^([01]\d|2[0-3]):[0-5]\d$/.test(time)
  ) && new Set(times).size === times.length;

  if (!validTimes) {
  return res.status(400).json({
    success: false,
    error: {
      code: "INVALID_TIMES",
      message: "Times must be valid HH:mm values without duplicates.",
    },
  });
}

const expectedTimes = {
  once_daily: 1,
  twice_daily: 2,
  thrice_daily: 3,
};

if (
  frequency !== "custom" &&
  times.length !== expectedTimes[frequency]
) {
  return res.status(400).json({
    success: false,
    error: {
      code: "FREQUENCY_TIME_MISMATCH",
      message: "The number of times must match the selected frequency.",
    },
  });
}

  // Validate dates
  const isValidDate = (date) => {
    if (
      typeof date !== "string" ||
      !/^\d{4}-\d{2}-\d{2}$/.test(date)
    ) {
      return false;
    }

    const parsedDate = new Date(`${date}T00:00:00.000Z`);

    return (
      !Number.isNaN(parsedDate.getTime()) &&
      parsedDate.toISOString().slice(0, 10) === date
    );
  };

  if (
    !isValidDate(startDate) ||
    (endDate !== undefined &&
      (!isValidDate(endDate) || endDate < startDate))
  ) {
    return res.status(400).json({
      success: false,
      error: {
        code: "INVALID_DATE",
        message: "Please provide valid medication dates.",
      },
    });
  }

  const timestamp = new Date().toISOString();
  const medication = {
    userId: req.user.uid,
    medicineName: medicineName.trim(),
    dosage: dosage.trim(),
    frequency,
    times,
    startDate,
    isActive: true,
    createdAt: timestamp,
    updatedAt: timestamp,
  };

  if (endDate !== undefined) {
    medication.endDate = endDate;
  }

  if (instructions !== undefined) {
    if (typeof instructions !== "string") {
      return res.status(400).json({
        success: false,
        error: {
          code: "VALIDATION_ERROR",
          message: "Instructions must be a string.",
        },
      });
    }

    medication.instructions = instructions.trim();
  }

  try {
    const docRef = await adminDb
      .collection("medications")
      .add(medication);

    return res.status(201).json({
      success: true,
      data: {
        id: docRef.id,
        medication,
      },
    });
  } catch (error) {
    console.error("Create reminder error:", error.message);

    return res.status(500).json({
      success: false,
      error: {
        code: "REMINDER_CREATE_FAILED",
        message: "Could not create the medication reminder.",
      },
    });
  }
};

// GET ALL MEDICATION REMINDERS
const getReminders = async (req, res) => {
  try {
    const snapshot = await adminDb
      .collection("medications")
      .where("userId", "==", req.user.uid)
      .get();

    const medications = snapshot.docs.map((doc) => ({
      id: doc.id,
      ...doc.data(),
    }));

    return res.status(200).json({
      success: true,
      data: { medications },
    });
  } catch (error) {
    console.error("Get reminders error:", error.message);

    return res.status(500).json({
      success: false,
      error: {
        code: "REMINDERS_FETCH_FAILED",
        message: "Could not retrieve medication reminders.",
      },
    });
  }
};

// UPDATE MEDICATION REMINDER
const updateReminder = async (req, res) => {
  const { id } = req.params;

  const {
    medicineName,
    dosage,
    frequency,
    times,
    startDate,
    endDate,
    instructions,
  } = req.body;

  try {
    const docRef = adminDb.collection("medications").doc(id);
    const doc = await docRef.get();

    // Check whether reminder exists
    if (!doc.exists) {
      return res.status(404).json({
        success: false,
        error: {
          code: "REMINDER_NOT_FOUND",
          message: "Medication reminder not found.",
        },
      });
    }

    // Check reminder ownership
    if (doc.data().userId !== req.user.uid) {
      return res.status(403).json({
        success: false,
        error: {
          code: "FORBIDDEN",
          message: "You cannot update this reminder.",
        },
      });
    }

    const updates = {};

    if (medicineName !== undefined) {
      if (typeof medicineName !== "string" || !medicineName.trim()) {
        return res.status(400).json({
          success: false,
          error: { code: "INVALID_MEDICINE_NAME", message: "Medicine name is required." },
        });
      }
      updates.medicineName = medicineName.trim();
    }

    if (dosage !== undefined) {
      if (typeof dosage !== "string" || !dosage.trim()) {
        return res.status(400).json({
          success: false,
          error: { code: "INVALID_DOSAGE", message: "Dosage is required." },
        });
      }
      updates.dosage = dosage.trim();
    }

    if (frequency !== undefined) {
      updates.frequency = frequency;
    }

    if (times !== undefined) {
      updates.times = times;
    }

    if (startDate !== undefined) {
      updates.startDate = startDate;
    }

    if (endDate !== undefined) {
      updates.endDate = endDate;
    }

    if (instructions !== undefined) {
      if (typeof instructions !== "string") {
        return res.status(400).json({
          success: false,
          error: { code: "INVALID_INSTRUCTIONS", message: "Instructions must be a string." },
        });
      }
      updates.instructions = instructions.trim();
    }

    if (Object.keys(updates).length === 0) {
      return res.status(400).json({
        success: false,
        error: {
          code: "NO_UPDATES",
          message: "Please provide at least one field to update.",
        },
      });
    }

    const current = doc.data();
    const finalFrequency = updates.frequency ?? current.frequency;
    const finalTimes = updates.times ?? current.times;

    const allowedFrequencies = [
      "once_daily",
      "twice_daily",
      "thrice_daily",
      "custom",
    ];

    if (!allowedFrequencies.includes(finalFrequency)) {
      return res.status(400).json({
        success: false,
        error: { code: "INVALID_FREQUENCY", message: "Invalid frequency." },
      });
    }

    const expectedTimes = {
      once_daily: 1,
      twice_daily: 2,
      thrice_daily: 3,
    };

    const validTimes =
      Array.isArray(finalTimes) &&
      finalTimes.length > 0 &&
      finalTimes.every(
        (time) =>
          typeof time === "string" &&
          /^([01]\d|2[0-3]):[0-5]\d$/.test(time)
      ) &&
      new Set(finalTimes).size === finalTimes.length;

    if (
      !validTimes ||
      (finalFrequency !== "custom" &&
        finalTimes.length !== expectedTimes[finalFrequency])
    ) {
      return res.status(400).json({
        success: false,
        error: { code: "INVALID_TIMES", message: "Invalid medication times." },
      });
    }

    const finalStartDate = updates.startDate ?? current.startDate;
    const finalEndDate = updates.endDate ?? current.endDate;

    const isValidDate = (date) => {
      if (typeof date !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
        return false;
      }

      const parsed = new Date(`${date}T00:00:00.000Z`);
      return (
        !Number.isNaN(parsed.getTime()) &&
        parsed.toISOString().slice(0, 10) === date
      );
    };

    if (
      !isValidDate(finalStartDate) ||
      (finalEndDate !== undefined &&
        finalEndDate !== null &&
        (!isValidDate(finalEndDate) || finalEndDate < finalStartDate))
    ) {
      return res.status(400).json({
        success: false,
        error: { code: "INVALID_DATE", message: "Invalid medication dates." },
      });
    }

    updates.updatedAt = new Date().toISOString();

    await docRef.update(updates);

    return res.status(200).json({
      success: true,
      data: {
        id,
        medication: {
          ...current,
          ...updates,
        },
      },
    });
  } catch (error) {
    console.error("Update reminder error:", error.message);

    return res.status(500).json({
      success: false,
      error: {
        code: "REMINDER_UPDATE_FAILED",
        message: "Could not update the medication reminder.",
      },
    });
  }
};

// LOG MEDICATION ADHERENCE
const logMedication = async (req, res) => {
  const { id } = req.params;
  const { scheduledTime, scheduledDate, status } = req.body;

  // Validate required fields
  if (
    typeof scheduledTime !== "string" ||
    !/^([01]\d|2[0-3]):[0-5]\d$/.test(scheduledTime) ||
    typeof scheduledDate !== "string" ||
    !/^\d{4}-\d{2}-\d{2}$/.test(scheduledDate) ||
    !["taken", "missed", "skipped"].includes(status)
  ) {
    return res.status(400).json({
      success: false,
      error: {
        code: "VALIDATION_ERROR",
        message: "Valid scheduled date, time, and status are required.",
      },
    });
  }

  try {
    // Find medication reminder
    const medicationRef = adminDb.collection("medications").doc(id);
    const medicationDoc = await medicationRef.get();

    if (!medicationDoc.exists) {
      return res.status(404).json({
        success: false,
        error: {
          code: "REMINDER_NOT_FOUND",
          message: "Medication reminder not found.",
        },
      });
    }

    // Check ownership
    if (medicationDoc.data().userId !== req.user.uid) {
      return res.status(403).json({
        success: false,
        error: {
          code: "FORBIDDEN",
          message: "You cannot log this medication.",
        },
      });
    }

    const timestamp = new Date().toISOString();

    const medicationLog = {
      userId: req.user.uid,
      medicationId: id,
      scheduledTime,
      scheduledDate,
      status,
      createdAt: timestamp,
    };

    if (status === "taken") {
      medicationLog.takenAt = timestamp;
    }

    const logRef = await adminDb
      .collection("medication_logs")
      .add(medicationLog);

    return res.status(201).json({
      success: true,
      data: {
        id: logRef.id,
        log: medicationLog,
      },
    });
  } catch (error) {
    console.error("Log medication error:", error.message);

    return res.status(500).json({
      success: false,
      error: {
        code: "MEDICATION_LOG_FAILED",
        message: "Could not save medication log.",
      },
    });
  }
};

 // DELETE MEDICATION REMINDER
const deleteReminder = async (req, res) => {
  const { id } = req.params;

  try {
    // Find the medication reminder
    const docRef = adminDb.collection("medications").doc(id);
    const doc = await docRef.get();

    // Check whether reminder exists
    if (!doc.exists) {
      return res.status(404).json({
        success: false,
        error: {
          code: "REMINDER_NOT_FOUND",
          message: "Medication reminder not found.",
        },
      });
    }

    // Check reminder ownership
    if (doc.data().userId !== req.user.uid) {
      return res.status(403).json({
        success: false,
        error: {
          code: "FORBIDDEN",
          message: "You cannot delete this reminder.",
        },
      });
    }

    // Delete reminder from Firestore
    await docRef.delete();

    return res.status(200).json({
      success: true,
      message: "Medication reminder deleted successfully.",
    });

  } catch (error) {
    console.error("Delete reminder error:", error.message);

    return res.status(500).json({
      success: false,
      error: {
        code: "REMINDER_DELETE_FAILED",
        message: "Could not delete the medication reminder.",
      },
    });
  }
};
  
// GET TODAY'S ACTIVE MEDICATION REMINDERS
const getTodayReminders = async (req, res) => {
  try {
    // Get today's date in Indian Standard Time
    const today = new Intl.DateTimeFormat("en-CA", {
      timeZone: "Asia/Kolkata",
      year: "numeric",
      month: "2-digit",
      day: "2-digit",
    }).format(new Date());

    // Fetch reminders belonging to the logged-in user
    const snapshot = await adminDb
      .collection("medications")
      .where("userId", "==", req.user.uid)
      .get();

    // Keep only active medications scheduled for today
    const medications = snapshot.docs
      .map((doc) => ({
        id: doc.id,
        ...doc.data(),
      }))
      .filter((medication) => {
        return (
          medication.isActive === true &&
          medication.startDate <= today &&
          (!medication.endDate || medication.endDate >= today)
        );
      });

    return res.status(200).json({
      success: true,
      data: {
        date: today,
        medications,
      },
    });
  } catch (error) {
    console.error("Get today's reminders error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to fetch today's reminders",
    });
  }
};

// GET MEDICATION ADHERENCE LOGS
const getMedicationLogs = async (req, res) => {
  try {
    const { date } = req.query;

    // Validate optional date filter
    if (
      date &&
      (!/^\d{4}-\d{2}-\d{2}$/.test(date) ||
        new Date(`${date}T00:00:00.000Z`).toISOString().slice(0, 10) !== date)
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid date. Use YYYY-MM-DD format.",
      });
    }

    // Fetch only logs belonging to the logged-in user
    let query = adminDb
      .collection("medication_logs")
      .where("userId", "==", req.user.uid);

    // Apply date filter when provided
    if (date) {
      query = query.where("scheduledDate", "==", date);
    }

    const snapshot = await query.get();

    const logs = snapshot.docs.map((doc) => ({
      id: doc.id,
      ...doc.data(),
    }));

    return res.status(200).json({
      success: true,
      data: {
        logs,
      },
    });
  } catch (error) {
    console.error("Get medication logs error:", error);

    return res.status(500).json({
      success: false,
      message: "Failed to fetch medication logs",
    });
  }
};

module.exports = {
  createReminder,
  getReminders,
  updateReminder,
  deleteReminder,
  getTodayReminders,
  getMedicationLogs,
  logMedication,
};
