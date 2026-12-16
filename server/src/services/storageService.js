const supabaseService = require("./supabaseService");

const REPORT_FOLDER = "medical-reports";

async function uploadReportFile(uid, file) {
  if (!uid || !file) {
    throw new Error("User ID and file are required for report upload.");
  }

  const result = await supabaseService.uploadFile(uid, file, REPORT_FOLDER);
  const signedUrl = await supabaseService.generateSignedUrl(uid, result.path);

  return {
    fileId: result.fileId,
    filePath: result.path,
    bucket: result.bucket,
    signedUrl,
    storageProvider: "supabase",
  };
}

async function getSignedReportUrl(uid, filePath) {
  if (!uid || !filePath) {
    throw new Error("User ID and file path are required.");
  }

  return supabaseService.generateSignedUrl(uid, filePath);
}

async function deleteReportFile(uid, filePath) {
  if (!uid || !filePath) {
    throw new Error("User ID and file path are required.");
  }

  return supabaseService.deleteFile(uid, filePath);
}

module.exports = {
  REPORT_FOLDER,
  uploadReportFile,
  getSignedReportUrl,
  deleteReportFile,
};
