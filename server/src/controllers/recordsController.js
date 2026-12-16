const { adminDb } = require("../services/firebaseAdmin");

const HEALTH_PROFILES_COLLECTION = "health_profiles";

const ALLOWED_FIELDS = [
    "bloodGroup",
    "height",
    "weight",
    "allergies",
    "existingConditions",
    "currentMedications",
];

const VALID_BLOOD_GROUPS = [
    "A+",
    "A-",
    "B+",
    "B-",
    "AB+",
    "AB-",
    "O+",
    "O-",
];

// GET HEALTH PROFILE
const getHealthProfile = async (req, res) => {
    try {
        const uid = req.user.uid;

        const profileRef = adminDb
            .collection(HEALTH_PROFILES_COLLECTION)
            .doc(uid);

        const profileDoc = await profileRef.get();

        if (!profileDoc.exists) {
            return res.status(200).json({
                success: true,
                profile: {
                    userId: uid,
                    bloodGroup: "",
                    height: null,
                    weight: null,
                    allergies: [],
                    existingConditions: [],
                    currentMedications: [],
                },
            });
        }

        return res.status(200).json({
            success: true,
            profile: profileDoc.data(),
        });

    } catch (error) {
        console.error("Get health profile error:", error.message);

        return res.status(500).json({
            success: false,
            error: {
                code: "HEALTH_PROFILE_FETCH_FAILED",
                message: "Unable to retrieve health profile.",
            },
        });
    }
};

// UPDATE HEALTH PROFILE
const updateHealthProfile = async (req, res) => {
    try {
        const uid = req.user.uid;
        const body = req.body || {};

        // Reject unexpected fields.
        const invalidFields = Object.keys(body).filter(
            field => !ALLOWED_FIELDS.includes(field) && field !== "userId"
        );

        if (invalidFields.length > 0) {
            return res.status(400).json({
                success: false,
                error: {
                    code: "INVALID_FIELDS",
                    message: "The request contains unsupported fields.",
                },
            });
        }

        // Validate blood group.
        if (body.bloodGroup !== undefined) {
            if (
                typeof body.bloodGroup !== "string" ||
                (
                    body.bloodGroup !== "" &&
                    !VALID_BLOOD_GROUPS.includes(body.bloodGroup)
                )
            ) {
                return res.status(400).json({
                    success: false,
                    error: {
                        code: "INVALID_BLOOD_GROUP",
                        message: "Please provide a valid blood group.",
                    },
                });
            }
        }

        // Validate height and weight.
        for (const field of ["height", "weight"]) {
            if (body[field] !== undefined) {
                const value = body[field];

                if (
                    value !== null &&
                    (
                        typeof value !== "number" ||
                        !Number.isFinite(value) ||
                        value <= 0 ||
                        (field === "height" && value > 300) ||
                        (field === "weight" && value > 1000)
                    )
                ) {
                    return res.status(400).json({
                        success: false,
                        error: {
                            code: "INVALID_MEASUREMENT",
                            message: `Invalid ${field} value.`,
                        },
                    });
                }
            }
        }

        // Validate list fields.
        for (const field of [
            "allergies",
            "existingConditions",
            "currentMedications",
        ]) {
            if (body[field] !== undefined) {
                if (
                    !Array.isArray(body[field]) ||
                    body[field].length > 100 ||
                    !body[field].every(
                        item =>
                            typeof item === "string" &&
                            item.trim().length > 0 &&
                            item.length <= 200
                    )
                ) {
                    return res.status(400).json({
                        success: false,
                        error: {
                            code: "INVALID_LIST_FIELD",
                            message: `Invalid ${field} value.`,
                        },
                    });
                }
            }
        }

        const profileRef = adminDb
            .collection(HEALTH_PROFILES_COLLECTION)
            .doc(uid);

        const existingDoc = await profileRef.get();

        const existingProfile = existingDoc.exists
            ? existingDoc.data()
            : {};

        const updates = {};

        for (const field of ALLOWED_FIELDS) {
            if (body[field] !== undefined) {
                updates[field] = Array.isArray(body[field])
                    ? body[field].map(item => item.trim())
                    : body[field];
            }
        }

        const timestamp = new Date().toISOString();

        const updatedProfile = {
            ...existingProfile,
            ...updates,
            userId: uid,
            createdAt: existingProfile.createdAt || timestamp,
            updatedAt: timestamp,
        };

        await profileRef.set(updatedProfile);

        return res.status(200).json({
            success: true,
            message: "Health profile updated successfully.",
            profile: updatedProfile,
        });

    } catch (error) {
        console.error("Update health profile error:", error.message);

        return res.status(500).json({
            success: false,
            error: {
                code: "HEALTH_PROFILE_UPDATE_FAILED",
                message: "Unable to update health profile.",
            },
        });
    }
};

module.exports = {
    getHealthProfile,
    updateHealthProfile,
};