const request = require("supertest");

const mockVerifyIdToken = jest.fn();
const mockSet = jest.fn();
const mockGet = jest.fn();
const mockDelete = jest.fn();
const mockWhereGet = jest.fn();
const mockWhere = jest.fn(() => ({ get: mockWhereGet }));
const mockDoc = jest.fn((id) => ({
  id: id || "report-generated-id",
  set: mockSet,
  get: mockGet,
  delete: mockDelete,
}));
const mockCollection = jest.fn(() => ({
  doc: mockDoc,
  where: mockWhere,
}));

jest.mock("../src/services/firebaseAdmin", () => ({
  adminAuth: {
    verifyIdToken: mockVerifyIdToken,
  },
  adminDb: {
    collection: mockCollection,
  },
}));

const mockUploadFile = jest.fn();
const mockGenerateSignedUrl = jest.fn();
const mockDeleteFile = jest.fn();

jest.mock("../src/services/supabaseService", () => ({
  STORAGE_BUCKET: "ArogyaVaani-files",
  SIGNED_URL_EXPIRY: 60,
  uploadFile: mockUploadFile,
  generateSignedUrl: mockGenerateSignedUrl,
  deleteFile: mockDeleteFile,
}));

const mockRecognize = jest.fn();
const mockTerminate = jest.fn();

jest.mock("tesseract.js", () => ({
  createWorker: jest.fn().mockResolvedValue({
    recognize: mockRecognize,
    terminate: mockTerminate,
  }),
}));

const mockPdfParse = jest.fn();
jest.mock("pdf-parse", () => mockPdfParse);

const mockGenerateContent = jest.fn();
jest.mock("../src/services/geminiService", () => ({
  geminiVisionModel: {
    generateContent: mockGenerateContent,
  },
}));

const app = require("../src/app");

const VALID_PNG_BUFFER = Buffer.from([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d,
]);
const VALID_PDF_BUFFER = Buffer.from("%PDF-1.4\n1 0 obj\n<<>>\nendobj\n");

const VALID_GEMINI_PAYLOAD = {
  reportTitle: "Complete Blood Count (CBC)",
  english: {
    summary: "Your hemoglobin is 13.8 g/dL, which is within the normal range.",
    keyFindings: [
      {
        parameter: "Hemoglobin",
        value: "13.8 g/dL",
        status: "Normal",
        explanation: "Hemoglobin carries oxygen throughout your body.",
      },
    ],
    nextSteps: ["Share this report with your doctor during your next visit."],
    disclaimer:
      "This simplified summary is for understanding only and is not a medical diagnosis. Please consult a qualified doctor.",
  },
  kannada: {
    summary: "ನಿಮ್ಮ ಹಿಮೋಗ್ಲೋಬಿನ್ 13.8 g/dL ಇದ್ದು ಸಾಮಾನ್ಯ ಮಟ್ಟದಲ್ಲಿದೆ.",
    keyFindings: [
      {
        parameter: "ಹಿಮೋಗ್ಲೋಬಿನ್ (Hemoglobin)",
        value: "13.8 g/dL",
        status: "Normal",
        explanation: "ಹಿಮೋಗ್ಲೋಬಿನ್ ದೇಹದ ಎಲ್ಲಾ ಭಾಗಗಳಿಗೆ ಆಮ್ಲಜನಕವನ್ನು ಸಾಗಿಸುತ್ತದೆ.",
      },
    ],
    nextSteps: ["ನಿಮ್ಮ ಮುಂದಿನ ಭೇಟಿಯಲ್ಲಿ ಈ ವರದಿಯನ್ನು ವೈದ್ಯರಿಗೆ ತೋರಿಸಿ."],
    disclaimer:
      "ಈ ಸರಳೀಕೃತ ಸಾರಾಂಶವು ಮಾಹಿತಿಗಾಗಿ ಮಾತ್ರ ಮತ್ತು ವೈದ್ಯಕೀಯ ರೋಗನಿರ್ಣಯವಲ್ಲ. ದಯವಿಟ್ಟು ಅರ್ಹ ವೈದ್ಯರನ್ನು ಸಂಪರ್ಕಿಸಿ.",
  },
};

describe("Member 4 Medical Reports API (/api/reports)", () => {
  beforeEach(() => {
    jest.clearAllMocks();

    mockVerifyIdToken.mockResolvedValue({
      uid: "user-123",
      email: "patient@arogyavaani.in",
    });

    mockUploadFile.mockResolvedValue({
      fileId: "11111111-1111-4111-8111-111111111111",
      path: "medical-reports/user-123/11111111-1111-4111-8111-111111111111",
      bucket: "ArogyaVaani-files",
    });

    mockGenerateSignedUrl.mockResolvedValue(
      "https://supabase.local/signed/medical-reports/user-123/11111111-1111-4111-8111-111111111111?token=abc"
    );

    mockDeleteFile.mockResolvedValue({
      path: "medical-reports/user-123/11111111-1111-4111-8111-111111111111",
      deleted: true,
    });

    mockRecognize.mockResolvedValue({
      data: { text: "Hemoglobin: 13.8 g/dL", confidence: 92 },
    });
    mockTerminate.mockResolvedValue();

    mockPdfParse.mockResolvedValue({
      text: "Complete Blood Count\nHemoglobin: 13.8 g/dL",
    });

    mockGenerateContent.mockResolvedValue({
      text: () => JSON.stringify(VALID_GEMINI_PAYLOAD),
    });

    mockSet.mockResolvedValue();
    mockDelete.mockResolvedValue();
  });

  test("0a. Missing Authorization header returns 401 Unauthorized", async () => {
    const res = await request(app).get("/api/reports");

    expect(res.status).toBe(401);
    expect(res.body.success).toBe(false);
    expect(mockWhere).not.toHaveBeenCalled();
  });

  test("0b. Invalid or expired Firebase token returns 401 Unauthorized", async () => {
    mockVerifyIdToken.mockRejectedValueOnce(new Error("Firebase ID token has expired."));

    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer invalid-token")
      .attach("file", VALID_PNG_BUFFER, {
        filename: "cbc-report.png",
        contentType: "image/png",
      });

    expect(res.status).toBe(401);
    expect(res.body.success).toBe(false);
    expect(mockUploadFile).not.toHaveBeenCalled();
  });

  test("1-3. Successful PNG image report upload, OCR, and English/Kannada simplification", async () => {
    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token")
      .attach("file", VALID_PNG_BUFFER, {
        filename: "cbc-report.png",
        contentType: "image/png",
      });

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.report.storageProvider).toBe("supabase");
    expect(res.body.report.ocrConfidence).toBe(92);
    expect(res.body.report.filePath).toBe(
      "medical-reports/user-123/11111111-1111-4111-8111-111111111111"
    );
    expect(res.body.report.signedUrl).toContain("token=abc");
    expect(mockUploadFile).toHaveBeenCalledWith(
      "user-123",
      expect.objectContaining({ mimetype: "image/png" }),
      "medical-reports"
    );
    expect(mockTerminate).toHaveBeenCalledTimes(1);
    expect(mockSet).toHaveBeenCalledTimes(1);
  });

  test("1b. Successful PDF report upload extracts PDF text with null OCR confidence", async () => {
    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token")
      .attach("file", VALID_PDF_BUFFER, {
        filename: "lab-report.pdf",
        contentType: "application/pdf",
      });

    expect(res.status).toBe(201);
    expect(res.body.success).toBe(true);
    expect(res.body.report.ocrConfidence).toBeNull();
    expect(mockPdfParse).toHaveBeenCalledTimes(1);
    expect(mockRecognize).not.toHaveBeenCalled();
    expect(mockSet).toHaveBeenCalledTimes(1);
  });

  test("4. Supabase upload failure aborts processing and does not save Firestore metadata", async () => {
    mockUploadFile.mockRejectedValueOnce(new Error("Supabase environment variables are missing."));

    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token")
      .attach("file", VALID_PNG_BUFFER, {
        filename: "cbc.png",
        contentType: "image/png",
      });

    expect(res.status).toBe(500);
    expect(res.body.success).toBe(false);
    expect(mockSet).not.toHaveBeenCalled();
  });

  test("5 & 8. Gemini failure cleans up uploaded Supabase file and does not save Firestore metadata", async () => {
    mockGenerateContent.mockRejectedValueOnce(new Error("Gemini quota exceeded"));

    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token")
      .attach("file", VALID_PNG_BUFFER, {
        filename: "cbc.png",
        contentType: "image/png",
      });

    expect(res.status).toBe(502);
    expect(res.body.error.code).toBe("GEMINI_ANALYSIS_FAILED");
    expect(mockDeleteFile).toHaveBeenCalledWith(
      "user-123",
      "medical-reports/user-123/11111111-1111-4111-8111-111111111111"
    );
    expect(mockSet).not.toHaveBeenCalled();
  });

  test("5b. Invalid Gemini JSON cleans up uploaded Supabase file and rejects malformed data", async () => {
    mockGenerateContent.mockResolvedValueOnce({ text: () => "Not valid JSON at all" });

    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token")
      .attach("file", VALID_PNG_BUFFER, {
        filename: "cbc.png",
        contentType: "image/png",
      });

    expect(res.status).toBe(502);
    expect(res.body.error.code).toBe("INVALID_AI_JSON");
    expect(mockDeleteFile).toHaveBeenCalledTimes(1);
    expect(mockSet).not.toHaveBeenCalled();
  });

  test("5c. Firestore save failure after successful file upload triggers Supabase file rollback", async () => {
    mockSet.mockRejectedValueOnce(new Error("Firestore write quota exceeded"));

    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token")
      .attach("file", VALID_PNG_BUFFER, {
        filename: "cbc.png",
        contentType: "image/png",
      });

    expect(res.status).toBe(500);
    expect(res.body.success).toBe(false);
    expect(mockDeleteFile).toHaveBeenCalledWith(
      "user-123",
      "medical-reports/user-123/11111111-1111-4111-8111-111111111111"
    );
  });

  test("5d. Storage cleanup failure during rollback still returns clean error response", async () => {
    mockSet.mockRejectedValueOnce(new Error("Firestore unavailable"));
    mockDeleteFile.mockRejectedValueOnce(new Error("Supabase cleanup network error"));

    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token")
      .attach("file", VALID_PNG_BUFFER, {
        filename: "cbc.png",
        contentType: "image/png",
      });

    expect(res.status).toBe(500);
    expect(res.body.success).toBe(false);
    expect(mockDeleteFile).toHaveBeenCalledTimes(1);
  });

  test("6. Invalid file format returns 415 Unsupported Media Type", async () => {
    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token")
      .attach("file", Buffer.from("plain text file"), {
        filename: "notes.txt",
        contentType: "text/plain",
      });

    expect(res.status).toBe(415);
    expect(mockUploadFile).not.toHaveBeenCalled();
    expect(mockSet).not.toHaveBeenCalled();
  });

  test("7. Missing file returns 400 Bad Request", async () => {
    const res = await request(app)
      .post("/api/reports/upload")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(400);
    expect(mockUploadFile).not.toHaveBeenCalled();
  });

  test("9. Authenticated user retrieves their own reports list filtered by authenticated UID", async () => {
    mockWhereGet.mockResolvedValueOnce({
      docs: [
        {
          data: () => ({
            id: "rep-1",
            uid: "user-123",
            reportTitle: "Lipid Profile",
            createdAt: "2026-12-09T10:00:00.000Z",
          }),
        },
      ],
    });

    const res = await request(app)
      .get("/api/reports")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(mockCollection).toHaveBeenCalledWith("reports");
    expect(mockWhere).toHaveBeenCalledWith("uid", "==", "user-123");
    expect(res.body.reports).toHaveLength(1);
    expect(res.body.reports[0].id).toBe("rep-1");
  });

  test("10. User cannot retrieve another user's report (403 Forbidden)", async () => {
    mockGet.mockResolvedValueOnce({
      exists: true,
      data: () => ({
        id: "rep-other",
        uid: "another-user-999",
        filePath: "medical-reports/another-user-999/11111111-1111-4111-8111-111111111111",
      }),
    });

    const res = await request(app)
      .get("/api/reports/rep-other")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(403);
    expect(mockGenerateSignedUrl).not.toHaveBeenCalled();
  });

  test("11. Signed URL is generated for the authenticated owner's file", async () => {
    const filePath = "medical-reports/user-123/11111111-1111-4111-8111-111111111111";
    mockGet.mockResolvedValueOnce({
      exists: true,
      data: () => ({ id: "rep-1", uid: "user-123", filePath }),
    });

    const res = await request(app)
      .get("/api/reports/rep-1")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(200);
    expect(mockGenerateSignedUrl).toHaveBeenCalledWith("user-123", filePath);
    expect(res.body.report.signedUrl).toContain("token=abc");
  });

  test("12. Missing report on GET /:id returns 404", async () => {
    mockGet.mockResolvedValueOnce({ exists: false });

    const res = await request(app)
      .get("/api/reports/non-existent")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(404);
  });

  test("13. Successful Supabase and Firestore deletion in proper order", async () => {
    const filePath = "medical-reports/user-123/11111111-1111-4111-8111-111111111111";
    const callOrder = [];

    mockGet.mockResolvedValueOnce({
      exists: true,
      data: () => ({ id: "rep-1", uid: "user-123", filePath }),
    });

    mockDeleteFile.mockImplementationOnce(async () => {
      callOrder.push("supabase-delete");
      return { path: filePath, deleted: true };
    });

    mockDelete.mockImplementationOnce(async () => {
      callOrder.push("firestore-delete");
    });

    const res = await request(app)
      .delete("/api/reports/rep-1")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(200);
    expect(mockDeleteFile).toHaveBeenCalledWith("user-123", filePath);
    expect(callOrder).toEqual(["supabase-delete", "firestore-delete"]);
  });

  test("14. User cannot delete another user's report (403 Forbidden)", async () => {
    mockGet.mockResolvedValueOnce({
      exists: true,
      data: () => ({
        id: "rep-other",
        uid: "another-user-999",
        filePath: "medical-reports/another-user-999/11111111-1111-4111-8111-111111111111",
      }),
    });

    const res = await request(app)
      .delete("/api/reports/rep-other")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(403);
    expect(mockDeleteFile).not.toHaveBeenCalled();
    expect(mockDelete).not.toHaveBeenCalled();
  });

  test("15. Supabase deletion failure does NOT delete Firestore metadata", async () => {
    mockGet.mockResolvedValueOnce({
      exists: true,
      data: () => ({
        id: "rep-1",
        uid: "user-123",
        filePath: "medical-reports/user-123/11111111-1111-4111-8111-111111111111",
      }),
    });

    mockDeleteFile.mockRejectedValueOnce(new Error("Storage bucket unreachable"));

    const res = await request(app)
      .delete("/api/reports/rep-1")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(500);
    expect(mockDelete).not.toHaveBeenCalled();
  });

  test("16. Missing report on DELETE /:id returns 404", async () => {
    mockGet.mockResolvedValueOnce({ exists: false });

    const res = await request(app)
      .delete("/api/reports/non-existent")
      .set("Authorization", "Bearer valid-token");

    expect(res.status).toBe(404);
    expect(mockDeleteFile).not.toHaveBeenCalled();
  });
});