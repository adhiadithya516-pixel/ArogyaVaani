const { adminAuth, adminDb } = require("../services/firebaseAdmin");

// REGISTER USER
const register = async (req, res) => {
  const { name, email, password } = req.body;

  if (
    typeof name !== "string" ||
    typeof email !== "string" ||
    typeof password !== "string" ||
    !name.trim() ||
    !email.trim() ||
    !password
  ) {
    return res.status(400).json({
      success: false,
      error: {
        code: "VALIDATION_ERROR",
        message: "Valid name, email, and password are required.",
      },
    });
  }

  const cleanName = name.trim();
  const cleanEmail = email.trim();
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

  if (!emailRegex.test(cleanEmail)) {
    return res.status(400).json({
      success: false,
      error: {
        code: "INVALID_EMAIL",
        message: "Please provide a valid email address.",
      },
    });
  }

  if (password.length < 8) {
    return res.status(400).json({
      success: false,
      error: {
        code: "WEAK_PASSWORD",
        message: "Password must contain at least 8 characters.",
      },
    });
  }

  let userRecord;

  try {
    userRecord = await adminAuth.createUser({
      displayName: cleanName,
      email: cleanEmail,
      password,
    });

    const timestamp = new Date().toISOString();

    const profile = {
      uid: userRecord.uid,
      name: cleanName,
      email: cleanEmail,
      emergencyContacts: [],
      createdAt: timestamp,
      updatedAt: timestamp,
    };

    await adminDb
      .collection("users")
      .doc(userRecord.uid)
      .set(profile);

    return res.status(201).json({
      success: true,
      data: { profile },
    });
  } catch (error) {
    if (userRecord) {
      try {
        await adminAuth.deleteUser(userRecord.uid);
      } catch (cleanupError) {
        console.error(
          "Registration cleanup error:",
          cleanupError.message
        );
      }
    }

    if (error.code === "auth/email-already-exists") {
      return res.status(409).json({
        success: false,
        error: {
          code: "EMAIL_ALREADY_EXISTS",
          message: "An account with this email already exists.",
        },
      });
    }

    console.error("Registration error:", error.message);

    return res.status(500).json({
      success: false,
      error: {
        code: "REGISTRATION_FAILED",
        message: "Could not create the account.",
      },
    });
  }
};

// GET USER PROFILE
const getProfile = async (req, res) => {
  try {
    const userDoc = await adminDb
      .collection("users")
      .doc(req.user.uid)
      .get();

    if (!userDoc.exists) {
      return res.status(404).json({
        success: false,
        error: {
          code: "PROFILE_NOT_FOUND",
          message: "User profile not found.",
        },
      });
    }

    return res.json({
      success: true,
      data: { profile: userDoc.data() },
    });
  } catch (error) {
    console.error("Get profile error:", error.message);

    return res.status(500).json({
      success: false,
      error: {
        code: "PROFILE_FETCH_FAILED",
        message: "Could not retrieve the user profile.",
      },
    });
  }
};

// VALIDATE EMERGENCY CONTACTS
const validateEmergencyContacts = (contacts) => {
  if (!Array.isArray(contacts)) {
    return "Emergency contacts must be an array.";
  }

  if (contacts.length > 5) {
    return "You can save a maximum of 5 emergency contacts.";
  }

  const phoneNumbers = new Set();

  for (const contact of contacts) {
    if (!contact || typeof contact !== "object" || Array.isArray(contact)) {
      return "Each emergency contact must be a valid object.";
    }

    const { name, phone, relationship } = contact;

    if (
      typeof name !== "string" ||
      !name.trim() ||
      name.trim().length > 60
    ) {
      return "Each contact must have a valid name (1–60 characters).";
    }

    if (
      typeof phone !== "string" ||
      !/^\+?[0-9\s()-]{7,20}$/.test(phone.trim())
    ) {
      return "Each contact must have a valid phone number.";
    }

    const digitsOnly = phone.replace(/\D/g, "");

    if (digitsOnly.length < 7 || digitsOnly.length > 15) {
      return "Phone numbers must contain between 7 and 15 digits.";
    }

    if (phoneNumbers.has(digitsOnly)) {
      return "Duplicate emergency contact phone numbers are not allowed.";
    }

    phoneNumbers.add(digitsOnly);

    if (
      typeof relationship !== "string" ||
      !relationship.trim() ||
      relationship.trim().length > 40
    ) {
      return "Each contact must have a valid relationship.";
    }
  }

  return null;
};

// UPDATE USER PROFILE
const updateProfile = async (req, res) => {
  const { name, emergencyContacts } = req.body;

  if (name === undefined && emergencyContacts === undefined) {
    return res.status(400).json({
      success: false,
      error: {
        code: "VALIDATION_ERROR",
        message: "Provide a name or emergency contacts to update.",
      },
    });
  }

  const updates = {};

  if (name !== undefined) {
    if (
      typeof name !== "string" ||
      !name.trim() ||
      name.trim().length > 100
    ) {
      return res.status(400).json({
        success: false,
        error: {
          code: "VALIDATION_ERROR",
          message: "Name must contain between 1 and 100 characters.",
        },
      });
    }

    updates.name = name.trim();
  }

  if (emergencyContacts !== undefined) {
    const validationError = validateEmergencyContacts(emergencyContacts);

    if (validationError) {
      return res.status(400).json({
        success: false,
        error: {
          code: "VALIDATION_ERROR",
          message: validationError,
        },
      });
    }

    updates.emergencyContacts = emergencyContacts.map((contact) => ({
      name: contact.name.trim(),
      phone: contact.phone.trim(),
      relationship: contact.relationship.trim(),
    }));
  }

  updates.updatedAt = new Date().toISOString();

  try {
    const userRef = adminDb
      .collection("users")
      .doc(req.user.uid);

    const userDoc = await userRef.get();

    if (!userDoc.exists) {
      return res.status(404).json({
        success: false,
        error: {
          code: "PROFILE_NOT_FOUND",
          message: "User profile not found.",
        },
      });
    }

    if (updates.name !== undefined) {
      await adminAuth.updateUser(req.user.uid, {
        displayName: updates.name,
      });
    }

    await userRef.update(updates);

    const updatedDoc = await userRef.get();

    return res.json({
      success: true,
      data: { profile: updatedDoc.data() },
    });
  } catch (error) {
    console.error("Update profile error:", error.message);

    return res.status(500).json({
      success: false,
      error: {
        code: "PROFILE_UPDATE_FAILED",
        message: "Could not update the user profile.",
      },
    });
  }
};

module.exports = {
  register,
  getProfile,
  updateProfile,
};
