const { adminDb } = require("../services/firebaseAdmin");

const {
    uploadFile,
    deleteFile,
} = require("../services/supabaseService");

const COLLECTION = "medical_records";
function isValidMedicalDocumentPath(uid, filePath) {
    if (typeof filePath !== "string") {
        return false;
    }

    const parts = filePath.split("/");

    if (parts.length !== 3) {
        return false;
    }

    const [folder, ownerUid, fileId] = parts;

    const validUUID =
        /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

    return (
        folder === "medical-records" &&
        ownerUid === uid &&
        validUUID.test(fileId)
    );
}

// GET /api/records
// Fetch only records belonging to the authenticated user.
const getMedicalRecords = async (req, res) => {
    try {
        const uid = req.user.uid;

        const snapshot = await adminDb
            .collection(COLLECTION)
            .where("userId", "==", uid)
            .get();

        const records = snapshot.docs.map((doc) => ({
            id: doc.id,
            ...doc.data(),
        }));

        // Newest records first.
        records.sort((a, b) => {
            return new Date(b.createdAt || 0) - new Date(a.createdAt || 0);
        });

        return res.status(200).json({
            success: true,
            records,
        });
    } catch (error) {
        console.error("Get medical records error:", error.message);

        return res.status(500).json({
            success: false,
            error: {
                code: "RECORDS_FETCH_FAILED",
                message: "Unable to retrieve medical records.",
            },
        });
    }
};


// POST /api/records
// Create a medical record for the authenticated user.
const createMedicalRecord = async (req, res) => {
    try {
        const uid = req.user.uid;

        const {
            title,
            recordType,
            description = "",
            documentUrl = "",
            recordDate = null,
        } = req.body;

        if (
            typeof title !== "string" ||
            !title.trim() ||
            title.trim().length > 150
        ) {
            return res.status(400).json({
                success: false,
                error: {
                    code: "INVALID_TITLE",
                    message: "A valid record title is required (maximum 150 characters).",
                },
            });
        }

        if (
            typeof recordType !== "string" ||
            !recordType.trim() ||
            recordType.trim().length > 100
        ) {
            return res.status(400).json({
                success: false,
                error: {
                    code: "INVALID_RECORD_TYPE",
                    message: "A valid record type is required.",
                },
            });
        }

        if (
            typeof description !== "string" ||
            description.length > 2000
        ) {
            return res.status(400).json({
                success: false,
                error: {
                    code: "INVALID_DESCRIPTION",
                    message: "Description must not exceed 2000 characters.",
                },
            });
        }

        if (
    typeof documentUrl !== "string" ||
    documentUrl.length > 500 ||
    (
        documentUrl.trim() !== "" &&
        !isValidMedicalDocumentPath(uid, documentUrl.trim())
    )
) {
    return res.status(400).json({
        success: false,
        error: {
            code: "INVALID_DOCUMENT_PATH",
            message: "Invalid document path or unauthorized document ownership.",
        },
    });
}
        let normalizedRecordDate = null;

        if (recordDate !== null && recordDate !== "") {
            const parsedDate = new Date(recordDate);

            if (Number.isNaN(parsedDate.getTime())) {
                return res.status(400).json({
                    success: false,
                    error: {
                        code: "INVALID_RECORD_DATE",
                        message: "Invalid record date.",
                    },
                });
            }

            normalizedRecordDate = parsedDate.toISOString();
        }

        const now = new Date().toISOString();

        const record = {
            userId: uid,
            title: title.trim(),
            recordType: recordType.trim(),
            description: description.trim(),
            documentUrl: documentUrl.trim(),
            recordDate: normalizedRecordDate,
            createdAt: now,
            updatedAt: now,
        };

        const documentRef = adminDb.collection(COLLECTION).doc();

        await documentRef.set(record);

        return res.status(201).json({
            success: true,
            id: documentRef.id,
            record: {
                id: documentRef.id,
                ...record,
            },
        });
    } catch (error) {
        console.error("Create medical record error:", error.message);

        return res.status(500).json({
            success: false,
            error: {
                code: "RECORD_CREATE_FAILED",
                message: "Unable to create medical record.",
            },
        });
    }
};


// POST /api/records/documents
// Upload a medical document to the user's own storage folder.
const uploadMedicalDocument = async (req, res) => {
    try {
        const uid = req.user.uid;

        if (!req.file) {
            return res.status(400).json({
                success: false,
                error: {
                    code: "FILE_REQUIRED",
                    message: "Please select a medical document.",
                },
            });
        }

        const result = await uploadFile(
            uid,
            req.file,
            "medical-records"
        );

        return res.status(201).json({
            success: true,
            documentUrl: result.path,
        });
    } catch (error) {
        console.error("Medical document upload error:", error.message);

        return res.status(400).json({
            success: false,
            error: {
                code: "DOCUMENT_UPLOAD_FAILED",
                message: "Unable to upload medical document.",
            },
        });
    }
};


// DELETE /api/records/:id
// Delete only a record owned by the authenticated user.
const deleteMedicalRecord = async (req, res) => {
    try {
        const uid = req.user.uid;
        const recordId = req.params.id;

        if (
            typeof recordId !== "string" ||
            !recordId.trim() ||
            recordId.includes("/")
        ) {
            return res.status(400).json({
                success: false,
                error: {
                    code: "INVALID_RECORD_ID",
                    message: "Invalid medical record ID.",
                },
            });
        }

        const documentRef = adminDb
            .collection(COLLECTION)
            .doc(recordId);

        const snapshot = await documentRef.get();

        if (!snapshot.exists) {
            return res.status(404).json({
                success: false,
                error: {
                    code: "RECORD_NOT_FOUND",
                    message: "Medical record not found.",
                },
            });
        }

        const record = snapshot.data();

        // Verify ownership before touching Supabase Storage.
        if (record.userId !== uid) {
            return res.status(403).json({
                success: false,
                error: {
                    code: "UNAUTHORIZED_RECORD_ACCESS",
                    message: "You are not authorized to delete this record.",
                },
            });
        }

        const documentPath = record.documentUrl;

        if (documentPath) {
            const pathParts = documentPath.split("/");

            // A medical record may only delete its own medical-records file.
            if (
                pathParts.length !== 3 ||
                pathParts[0] !== "medical-records" ||
                pathParts[1] !== uid
            ) {
                return res.status(400).json({
                    success: false,
                    error: {
                        code: "INVALID_DOCUMENT_PATH",
                        message: "The attached document path is invalid.",
                    },
                });
            }

            // Supabase validates UID ownership and UUID format again.
            await deleteFile(uid, documentPath);
        }

        // Delete Firestore document only after successful storage deletion.
        await documentRef.delete();

        return res.status(200).json({
            success: true,
            message: "Medical record deleted successfully.",
        });
    } catch (error) {
        console.error("Delete medical record error:", error.message);

        return res.status(500).json({
            success: false,
            error: {
                code: "RECORD_DELETE_FAILED",
                message: "Unable to delete medical record.",
            },
        });
    }
};


module.exports = {
    getMedicalRecords,
    createMedicalRecord,
    uploadMedicalDocument,
    deleteMedicalRecord,
};