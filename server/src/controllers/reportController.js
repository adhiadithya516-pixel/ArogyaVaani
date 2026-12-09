const { adminDb } = require("../services/firebaseAdmin");
const {
  uploadReportFile,
  getSignedReportUrl,
  deleteReportFile,
} = require("../services/storageService");
const {
  extractReportText,
  simplifyMedicalReport,
} = require("../services/reportService");

const REPORTS_COLLECTION = "reports";

const uploadAndAnalyzeReport = async (req, res) => {
  const uid = req.user?.uid;
  if (!uid) {
    return res.status(401).json({
      success: false,
      error: {
        code: "UNAUTHORIZED",
        message: "Authenticated user is required.",
      },
    });
  }

  if (!req.file) {
    return res.status(400).json({
      success: false,
      error: {
        code: "FILE_REQUIRED",
        message: "Please upload a medical report file (PDF, JPEG, or PNG).",
      },
    });
  }

  const { buffer, mimetype, originalname } = req.file;
  let storageResult = null;

  try {
    // 1. Upload original private file to Supabase Storage first
    storageResult = await uploadReportFile(uid, req.file);

    // 2. Extract text (PDF text or Tesseract image OCR) and simplify with Gemini
    const ocrResult = await extractReportText(buffer, mimetype);
    const simplified = await simplifyMedicalReport({
      rawText: ocrResult.rawText,
      buffer,
      mimetype,
    });

    // 3. Save metadata in Firestore only after storage + AI processing succeed
    const docRef = adminDb.collection(REPORTS_COLLECTION).doc();
    const now = new Date().toISOString();

    const reportRecord = {
      id: docRef.id,
      uid,
      fileName: originalname || "report",
      mimeType: mimetype,
      storageProvider: storageResult.storageProvider,
      bucket: storageResult.bucket,
      filePath: storageResult.filePath,
      ocrText: ocrResult.rawText,
      ocrConfidence: ocrResult.confidence,
      reportTitle: simplified.reportTitle,
      english: simplified.english,
      kannada: simplified.kannada,
      createdAt: now,
    };

    await docRef.set(reportRecord);

    return res.status(201).json({
      success: true,
      report: {
        ...reportRecord,
        signedUrl: storageResult.signedUrl,
      },
    });
  } catch (error) {
    // Roll back uploaded Supabase file if subsequent processing or Firestore save fails
    if (storageResult?.filePath) {
      try {
        await deleteReportFile(uid, storageResult.filePath);
      } catch (cleanupError) {
        console.error("Failed to clean up orphaned report file:", cleanupError);
      }
    }

    console.error("Error processing medical report:", error);
    const statusCode = error.statusCode || 500;

    return res.status(statusCode).json({
      success: false,
      error: {
        code: error.code || "REPORT_PROCESSING_FAILED",
        message: error.message || "Failed to process and simplify the medical report.",
      },
    });
  }
};

const getUserReports = async (req, res) => {
  try {
    const uid = req.user?.uid;
    if (!uid) {
      return res.status(401).json({
        success: false,
        error: {
          code: "UNAUTHORIZED",
          message: "Authenticated user is required.",
        },
      });
    }

    const snapshot = await adminDb
      .collection(REPORTS_COLLECTION)
      .where("uid", "==", uid)
      .get();

    const reports = snapshot.docs
      .map((doc) => doc.data())
      .sort((a, b) => (b.createdAt || "").localeCompare(a.createdAt || ""));

    return res.status(200).json({
      success: true,
      reports,
    });
  } catch (error) {
    console.error("Error fetching user reports:", error);

    return res.status(500).json({
      success: false,
      error: {
        code: "REPORTS_FETCH_FAILED",
        message: "Failed to retrieve medical reports.",
      },
    });
  }
};

const getReportById = async (req, res) => {
  try {
    const uid = req.user?.uid;
    const { id } = req.params;

    const docSnap = await adminDb.collection(REPORTS_COLLECTION).doc(id).get();

    if (!docSnap.exists) {
      return res.status(404).json({
        success: false,
        error: {
          code: "REPORT_NOT_FOUND",
          message: "Medical report not found.",
        },
      });
    }

    const report = docSnap.data();

    if (report.uid !== uid) {
      return res.status(403).json({
        success: false,
        error: {
          code: "FORBIDDEN_REPORT_ACCESS",
          message: "You do not have permission to view this report.",
        },
      });
    }

    const signedUrl = await getSignedReportUrl(uid, report.filePath);

    return res.status(200).json({
      success: true,
      report: {
        ...report,
        signedUrl,
      },
    });
  } catch (error) {
    console.error("Error fetching report details:", error);

    return res.status(500).json({
      success: false,
      error: {
        code: "REPORT_DETAIL_FAILED",
        message: "Failed to retrieve medical report details.",
      },
    });
  }
};

const deleteReport = async (req, res) => {
  try {
    const uid = req.user?.uid;
    const { id } = req.params;

    // 1. Fetch Firestore document
    const docRef = adminDb.collection(REPORTS_COLLECTION).doc(id);
    const docSnap = await docRef.get();

    if (!docSnap.exists) {
      return res.status(404).json({
        success: false,
        error: {
          code: "REPORT_NOT_FOUND",
          message: "Medical report not found.",
        },
      });
    }

    const report = docSnap.data();

    // 2. Verify UID ownership before deleting storage or metadata
    if (report.uid !== uid) {
      return res.status(403).json({
        success: false,
        error: {
          code: "FORBIDDEN_REPORT_ACCESS",
          message: "You do not have permission to delete this report.",
        },
      });
    }

    // 3. Delete Supabase file first; if storage deletion fails, Firestore doc remains intact
    await deleteReportFile(uid, report.filePath);

    // 4. Delete Firestore document only after successful storage deletion
    await docRef.delete();

    return res.status(200).json({
      success: true,
      message: "Medical report deleted successfully.",
    });
  } catch (error) {
    console.error("Error deleting report:", error);

    return res.status(500).json({
      success: false,
      error: {
        code: "REPORT_DELETE_FAILED",
        message: "Failed to delete medical report.",
      },
    });
  }
};

module.exports = {
  uploadAndAnalyzeReport,
  getUserReports,
  getReportById,
  deleteReport,
};
