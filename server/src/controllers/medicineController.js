const { adminDb: defaultAdminDb } = require("../services/firebaseAdmin");
const sharedStorageService = require("../services/supabaseService");
const { FieldValue } = require("firebase-admin/firestore");

const DISCLAIMER = "AI-generated identification can be incorrect. Verify the medicine and all use with a pharmacist or qualified healthcare professional. Do not use this result to make treatment decisions.";
const IDENTIFICATION_DEADLINE_MS = 45_000;
const MEDICINE_PROMPT = `Examine this medicine package image. Respond with JSON only, with exactly these keys: identificationStatus, identifiedMedicine, medicineInfo. identificationStatus must be one of "identified", "uncertain", or "not_medicine". Use "identified" only when the package text or visual evidence clearly supports a specific medicine; otherwise use "uncertain". Use "not_medicine" if the image does not show medicine packaging. identifiedMedicine must be a concise name only when identified, otherwise an empty string. medicineInfo must be an object containing only details legible in or reliably identified from the package, such as activeIngredients, strength, dosageForm, manufacturer, or labeledUse. Do not infer dosage, safety, or medical advice. Do not return confidence scores or percentages.`;

const IDENTIFICATION_STATUSES = new Set([
  "identified",
  "uncertain",
  "not_medicine",
]);
const STORAGE_BUCKET = "ArogyaVaani-files";
const MEDICINE_IMAGE_PATH = (uid) =>
  new RegExp(`^medicine-images/${escapeRegExp(uid)}/([0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12})$`, "i");

function escapeRegExp(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function isValidMedicineStoragePath(uid, path) {
  return typeof uid === "string" && typeof path === "string" && MEDICINE_IMAGE_PATH(uid).test(path);
}

function isValidMedicineStorageMetadata(uid, metadata) {
  if (!metadata || typeof metadata !== "object" || Array.isArray(metadata)) return false;
  if (metadata.bucket !== STORAGE_BUCKET || typeof metadata.fileId !== "string") return false;
  const match = typeof metadata.path === "string" && MEDICINE_IMAGE_PATH(uid).exec(metadata.path);
  return Boolean(match && match[1] === metadata.fileId);
}

function parseMedicineResponse(text) {
  if (typeof text !== "string" || text.trim().length === 0) {
    throw new Error("Gemini returned no medicine identification text.");
  }

  const normalized = text
    .trim()
    .replace(/^```(?:json)?\s*/i, "")
    .replace(/\s*```$/, "");
  let result;
  try {
    result = JSON.parse(normalized);
  } catch (_) {
    throw new Error("Gemini returned malformed medicine identification JSON.");
  }

  if (!result || typeof result !== "object" || Array.isArray(result)) {
    throw new Error("Gemini returned an invalid medicine identification object.");
  }

  const expectedKeys = ["identificationStatus", "identifiedMedicine", "medicineInfo"];
  if (
    Object.keys(result).length !== expectedKeys.length ||
    expectedKeys.some((key) => !Object.prototype.hasOwnProperty.call(result, key))
  ) {
    throw new Error("Gemini returned unexpected medicine identification fields.");
  }

  if (!IDENTIFICATION_STATUSES.has(result.identificationStatus)) {
    throw new Error("Gemini returned an invalid medicine identification status.");
  }
  if (typeof result.identifiedMedicine !== "string") {
    throw new Error("Gemini returned an invalid medicine name.");
  }
  if (!isJsonObject(result.medicineInfo)) {
    throw new Error("Gemini returned invalid medicine information.");
  }

  if (result.identificationStatus === "identified") {
    const identifiedMedicine = result.identifiedMedicine.trim();
    if (!identifiedMedicine || identifiedMedicine.length > 200) {
      throw new Error("Gemini returned an invalid identified medicine name.");
    }
    return { ...result, identifiedMedicine };
  }

  // Do not display a guessed name or details for uncertain/non-medicine cases.
  return {
    ...result,
    identifiedMedicine: "",
    medicineInfo: {},
  };
}

function isJsonObject(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return false;
  return Object.keys(value).every((key) => isJsonValue(value[key]));
}

function isJsonValue(value) {
  if (value === null || typeof value === "string" || typeof value === "boolean") {
    return true;
  }
  if (typeof value === "number") return Number.isFinite(value);
  if (Array.isArray(value)) return value.every(isJsonValue);
  if (typeof value === "object") return isJsonObject(value);
  return false;
}

function awaitWithSignal(operation, signal) {
  if (signal.aborted) {
    return Promise.reject(signal.reason || new Error("Request aborted."));
  }

  return new Promise((resolve, reject) => {
    let settled = false;
    const cleanup = () => signal.removeEventListener("abort", onAbort);
    const onAbort = () => {
      if (settled) return;
      settled = true;
      cleanup();
      reject(signal.reason || new Error("Request aborted."));
    };

    signal.addEventListener("abort", onAbort, { once: true });
    Promise.resolve(operation).then(
      (value) => {
        if (settled) return;
        settled = true;
        cleanup();
        resolve(value);
      },
      (error) => {
        if (settled) return;
        settled = true;
        cleanup();
        reject(error);
      },
    );
  });
}

function toIsoString(value) {
  try {
    let date;
    if (value instanceof Date) date = value;
    else if (value && typeof value.toDate === "function") date = value.toDate();
    else if (typeof value === "string") date = new Date(value);
    if (!(date instanceof Date) || !Number.isFinite(date.getTime())) return null;
    return date.toISOString();
  } catch (_) {
    return null;
  }
}

function createMedicineController({
  adminDb = defaultAdminDb,
  geminiVisionModel = null,
  serverTimestamp = () => FieldValue.serverTimestamp(),
  storageService = sharedStorageService,
  deadlineMs = IDENTIFICATION_DEADLINE_MS,
} = {}) {
  async function identifyMedicine(req, res) {
    const uid = req.user?.uid;
    const file = req.file;
    if (!uid) {
      return res.status(401).json({
        success: false,
        error: { code: "AUTH_TOKEN_MISSING", message: "Authentication is required." },
      });
    }
    if (!file || !["image/jpeg", "image/png"].includes(file.mimetype)) {
      return res.status(415).json({
        success: false,
        error: { code: "INVALID_MEDICINE_IMAGE", message: "Upload a JPEG or PNG medicine image." },
      });
    }

    const abortController = new AbortController();
    const deadlineError = Object.assign(
      new Error("Medicine identification deadline exceeded."),
      { name: "TimeoutError" },
    );
    let deadlineExpired = false;
    let clientDisconnected = false;
    let fileMetadata = null;
    let historyRef = null;
    let cleanupPromise = null;
    const timer = setTimeout(() => {
      deadlineExpired = true;
      abortController.abort(deadlineError);
    }, deadlineMs);

    const abortForDisconnect = () => {
      clientDisconnected = true;
      if (!abortController.signal.aborted) abortController.abort();
    };
    const onResponseClose = () => {
      if (!res.writableFinished) abortForDisconnect();
    };
    const canRespond = () => !clientDisconnected && !res.destroyed && !res.writableEnded;
    const cleanupStoredImage = () => {
      if (!storageService || !fileMetadata?.path) return Promise.resolve();
      if (!cleanupPromise) {
        cleanupPromise = storageService
          .deleteFile(uid, fileMetadata.path)
          .catch((error) => console.error("Medicine image cleanup failed:", error.message));
      }
      return cleanupPromise;
    };

    req.once("aborted", abortForDisconnect);
    res.once("close", onResponseClose);
    if (req.aborted || res.destroyed || res.writableEnded) {
      abortForDisconnect();
    }

    try {
      if (abortController.signal.aborted) return;

      if (storageService) {
        const upload = Promise.resolve().then(() =>
          storageService.uploadFile(uid, file, "medicine-images"),
        );
        upload.then((metadata) => {
          // Keep only a UID-scoped path as a cleanup candidate until all metadata
          // fields have passed validation.
          if (isValidMedicineStoragePath(uid, metadata?.path)) {
            fileMetadata = { path: metadata.path };
          }
          if (abortController.signal.aborted) void cleanupStoredImage();
        }, () => {});
        try {
          const metadata = await awaitWithSignal(upload, abortController.signal);
          if (!isValidMedicineStorageMetadata(uid, metadata)) {
            throw Object.assign(new Error("Storage returned invalid medicine image metadata."), {
              code: "MEDICINE_STORAGE_INVALID_RESPONSE",
            });
          }
          fileMetadata = metadata;
        } catch (error) {
          if (abortController.signal.aborted || error.code === "MEDICINE_STORAGE_INVALID_RESPONSE") {
            throw error;
          }
          throw Object.assign(new Error("Medicine image upload failed."), {
            code: "MEDICINE_IMAGE_UPLOAD_FAILED",
          });
        }
      }

      if (abortController.signal.aborted) return;

      // Load the shared client on demand so unrelated routes (for example
      // health checks) remain available when medicine credentials are absent.
      const model = geminiVisionModel || require("../services/geminiService").geminiVisionModel;
      const analysis = await awaitWithSignal(
        model.generateContent({
          contents: [{
            role: "user",
            parts: [
              { text: MEDICINE_PROMPT },
              {
                inlineData: {
                  mimeType: file.mimetype,
                  data: file.buffer.toString("base64"),
                },
              },
            ],
          }],
          config: { abortSignal: abortController.signal },
        }),
        abortController.signal,
      );

      if (abortController.signal.aborted) return;
      const medicine = parseMedicineResponse(analysis?.text);
      historyRef = adminDb.collection("medicine_lookups").doc();
      const record = {
        lookupId: historyRef.id,
        userId: uid,
        filePath: fileMetadata?.path ?? null,
        identifiedMedicine: medicine.identifiedMedicine,
        medicineInfo: medicine.medicineInfo,
        disclaimer: DISCLAIMER,
        identificationStatus: medicine.identificationStatus,
        createdAt: serverTimestamp(),
      };

      const write = historyRef.set(record);
      try {
        await awaitWithSignal(write, abortController.signal);
      } catch (error) {
        if (abortController.signal.aborted) {
          write.then(() => historyRef.delete()).catch((cleanupError) => {
            console.error("Medicine history cleanup failed:", cleanupError.message);
          });
          throw error;
        }
        throw Object.assign(new Error("Medicine history could not be saved."), {
          code: "MEDICINE_HISTORY_SAVE_FAILED",
        });
      }

      if (abortController.signal.aborted) {
        await historyRef.delete().catch((error) => {
          console.error("Medicine history cleanup failed:", error.message);
        });
        return;
      }

      let imageUrl = null;
      if (storageService && fileMetadata?.path) {
        try {
          imageUrl = await storageService.generateSignedUrl(uid, fileMetadata.path);
        } catch (error) {
          console.warn("Medicine image URL unavailable:", error.message);
        }
      }

      return res.status(200).json({
        success: true,
        data: {
          ...medicine,
          disclaimer: DISCLAIMER,
          lookupId: historyRef.id,
          file: fileMetadata ? { ...fileMetadata, url: imageUrl } : null,
          storageStatus: storageService ? "stored" : "pending",
        },
      });
    } catch (error) {
      await cleanupStoredImage();
      if (!canRespond()) return;

      if (abortController.signal.aborted && !deadlineExpired) return;
      if (error.code === "MEDICINE_IMAGE_UPLOAD_FAILED") {
        console.error("Medicine image upload error:", error.message);
        return res.status(502).json({
          success: false,
          error: {
            code: error.code,
            message: "The image could not be uploaded right now. Please try again.",
          },
        });
      }
      if (error.code === "MEDICINE_STORAGE_INVALID_RESPONSE") {
        console.error("Medicine storage response error:", error.message);
        return res.status(502).json({
          success: false,
          error: {
            code: error.code,
            message: "The image storage service returned an invalid response.",
          },
        });
      }
      if (error.code === "MEDICINE_HISTORY_SAVE_FAILED") {
        console.error("Medicine history save error:", error.message);
        return res.status(502).json({
          success: false,
          error: {
            code: error.code,
            message: "The identification could not be saved right now. Please try again.",
          },
        });
      }

      const malformed = error.message?.startsWith("Gemini returned");
      console.error("Medicine identification error:", error.message);
      return res.status(502).json({
        success: false,
        error: {
          code: malformed ? "MEDICINE_ANALYSIS_INVALID" : "MEDICINE_ANALYSIS_FAILED",
          message: malformed
            ? "The medicine service returned an invalid result. Please try again."
            : "The image could not be analyzed right now. Please try again.",
        },
      });
    } finally {
      clearTimeout(timer);
      req.removeListener("aborted", abortForDisconnect);
      res.removeListener("close", onResponseClose);
    }
  }

  async function getMedicineHistory(req, res) {
    const uid = req.user?.uid;
    if (!uid) {
      return res.status(401).json({
        success: false,
        error: { code: "AUTH_TOKEN_MISSING", message: "Authentication is required." },
      });
    }

    try {
      const snapshot = await adminDb
        .collection("medicine_lookups")
        .where("userId", "==", uid)
        .orderBy("createdAt", "desc")
        .limit(30)
        .get();

      const records = [];
      for (const document of snapshot.docs) {
        const data = document.data();
        const safeRecord = sanitizeHistoryRecord(document.id, data, uid);
        if (!safeRecord) continue;

        if (storageService && safeRecord.filePath) {
          try {
            safeRecord.imageUrl = await storageService.generateSignedUrl(uid, safeRecord.filePath);
          } catch (error) {
            console.warn("Medicine history image URL unavailable:", error.message);
          }
        }
        records.push(safeRecord);
      }

      return res.status(200).json({ success: true, data: records });
    } catch (error) {
      console.error("Medicine history retrieval error:", error.message);
      return res.status(502).json({
        success: false,
        error: {
          code: "MEDICINE_HISTORY_FETCH_FAILED",
          message: "Medicine history could not be loaded right now. Please try again.",
        },
      });
    }
  }

  return { identifyMedicine, getMedicineHistory };
}

function sanitizeHistoryRecord(documentId, data, uid) {
  if (!data || typeof data !== "object" || Array.isArray(data)) return null;
  if (data.userId !== uid) return null;
  if (!IDENTIFICATION_STATUSES.has(data.identificationStatus)) return null;
  if (typeof data.identifiedMedicine !== "string") return null;
  if (data.identificationStatus === "identified" && !data.identifiedMedicine.trim()) return null;
  if (!isJsonObject(data.medicineInfo) || typeof data.disclaimer !== "string") return null;
  if (data.filePath !== null && data.filePath !== undefined && typeof data.filePath !== "string") return null;

  const createdAt = toIsoString(data.createdAt);
  if (!createdAt) return null;

  return {
    lookupId: typeof data.lookupId === "string" && data.lookupId ? data.lookupId : documentId,
    userId: uid,
    filePath: data.filePath ?? null,
    imageUrl: null,
    identifiedMedicine: data.identificationStatus === "identified"
      ? data.identifiedMedicine
      : "",
    medicineInfo: data.identificationStatus === "identified"
      ? data.medicineInfo
      : {},
    disclaimer: data.disclaimer,
    identificationStatus: data.identificationStatus,
    createdAt,
  };
}

const controller = createMedicineController();

module.exports = {
  DISCLAIMER,
  MEDICINE_PROMPT,
  parseMedicineResponse,
  sanitizeHistoryRecord,
  createMedicineController,
  ...controller,
};
