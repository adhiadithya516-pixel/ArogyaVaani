const REPORT_FOLDER = "medical-reports";

function getSupabaseService() {
  if (!process.env.SUPABASE_URL || !process.env.SUPABASE_SECRET_KEY) {
    return null;
  }
  return require("./supabaseService");
}

async function uploadReportImage(params = {}) {
  const uid = params.uid || params.userId;
  const file = params.file || (params.buffer ? {
    buffer: params.buffer,
    mimetype: params.mimetype || params.mimeType,
    originalname: params.originalname || params.originalName || "report.jpg",
    size: params.buffer.length,
  } : null);

  if (!uid || !file) {
    throw new Error("User ID and file are required for report upload.");
  }

  const supabaseService = getSupabaseService();
  if (!supabaseService) {
    return {
      fileId: null,
      filePath: null,
      bucket: "ArogyaVaani-files",
      publicUrl: null,
      storageProvider: "pending-supabase",
      skipped: true,
    };
  }

  const result = await supabaseService.uploadFile(uid, file, REPORT_FOLDER);
  return {
    fileId: result.fileId,
    filePath: result.path,
    bucket: result.bucket,
    publicUrl: null,
    storageProvider: "supabase",
    skipped: false,
  };
}

async function getSignedReportUrl(uidOrPath, maybePath, expiresInSeconds = 60) {
  const uid = maybePath ? uidOrPath : null;
  const filePath = maybePath || uidOrPath;
  if (!filePath) return null;

  const supabaseService = getSupabaseService();
  if (!supabaseService || !uid) return null;

  return supabaseService.generateSignedUrl(uid, filePath, expiresInSeconds);
}

async function deleteReportFile(uid, filePath) {
  if (!filePath) return { path: null, deleted: false };
  const supabaseService = getSupabaseService();
  if (!supabaseService) return { path: filePath, deleted: false, skipped: true };

  return supabaseService.deleteFile(uid, filePath);
}

module.exports = {
  REPORT_FOLDER,
  uploadReportImage,
  getSignedReportUrl,
  deleteReportFile,
};
