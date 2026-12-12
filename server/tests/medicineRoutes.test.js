const mockAdminAuth = { verifyIdToken: jest.fn() };
const mockAdminDb = { collection: jest.fn() };
const mockGeminiVisionModel = { generateContent: jest.fn() };
const mockStorage = {
  uploadFile: jest.fn(),
  generateSignedUrl: jest.fn(),
  deleteFile: jest.fn(),
};
const mockServerTimestamp = jest.fn(() => "SERVER_TIMESTAMP");
const mockHistoryRef = {
  id: "lookup-test-1",
  set: jest.fn(),
  delete: jest.fn(),
};
const mockWhere = jest.fn();
const mockOrderBy = jest.fn();
const mockLimit = jest.fn();
const mockGet = jest.fn();
const { EventEmitter } = require("events");
const http = require("http");

jest.mock("../src/services/firebaseAdmin", () => ({
  adminAuth: mockAdminAuth,
  adminDb: mockAdminDb,
}));
jest.mock("../src/services/geminiService", () => ({
  geminiVisionModel: mockGeminiVisionModel,
}));
jest.mock("../src/services/supabaseService", () => mockStorage);
jest.mock("firebase-admin/firestore", () => ({
  FieldValue: { serverTimestamp: mockServerTimestamp },
}));

const express = require("express");
const request = require("supertest");
const app = require("../src/app");
const { createMedicineRouter } = require("../src/routes/medicineRoutes");
const { createMedicineController } = require("../src/controllers/medicineController");

const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 0x10, 0x4a, 0x46, 0x49, 0x46]);
const identifiedResult = {
  identificationStatus: "identified",
  identifiedMedicine: "Example tablet",
  medicineInfo: { strength: "10 mg", activeIngredients: ["Example ingredient"] },
};
const validStorageMetadata = {
  fileId: "123e4567-e89b-42d3-a456-426614174000",
  path: "medicine-images/verified-user-123/123e4567-e89b-42d3-a456-426614174000",
  bucket: "ArogyaVaani-files",
};

function makeStorageService(overrides = {}) {
  return {
    uploadFile: jest.fn().mockResolvedValue(validStorageMetadata),
    generateSignedUrl: jest.fn().mockResolvedValue("https://signed.example/image"),
    deleteFile: jest.fn().mockResolvedValue({ deleted: true }),
    ...overrides,
  };
}

function makeAuthenticatedMedicineApp(router = require("../src/routes/medicineRoutes")) {
  const testApp = express();
  testApp.use("/api/medicine", router);
  return testApp;
}

function attachImage(testRequest, image = jpeg, contentType = "image/jpeg") {
  return testRequest
    .set("Authorization", "Bearer valid-firebase-token")
    .attach("file", image, { filename: "medicine.jpg", contentType });
}

beforeEach(() => {
  jest.clearAllMocks();
  mockAdminAuth.verifyIdToken.mockResolvedValue({ uid: "verified-user-123" });
  mockHistoryRef.set.mockResolvedValue(undefined);
  mockHistoryRef.delete.mockResolvedValue(undefined);
  mockGet.mockResolvedValue({ docs: [] });
  mockLimit.mockReturnValue({ get: mockGet });
  mockOrderBy.mockReturnValue({ limit: mockLimit });
  mockWhere.mockReturnValue({ orderBy: mockOrderBy });
  mockAdminDb.collection.mockImplementation((name) => {
    if (name !== "medicine_lookups") throw new Error(`Unexpected collection: ${name}`);
    return {
      doc: () => mockHistoryRef,
      where: mockWhere,
    };
  });
  mockGeminiVisionModel.generateContent.mockResolvedValue({
    text: JSON.stringify(identifiedResult),
  });
  mockStorage.uploadFile.mockResolvedValue(validStorageMetadata);
  mockStorage.generateSignedUrl.mockResolvedValue("https://signed.example/image");
  mockStorage.deleteFile.mockResolvedValue({ deleted: true });
});

describe("POST /api/medicine/identify", () => {
  test("uploads through shared storage, identifies a medicine and saves a UID-owned history record", async () => {
    const response = await attachImage(
      request(app).post("/api/medicine/identify")
        .field("userId", "attacker-supplied-user"),
    );

    expect(response.status).toBe(200);
    expect(response.body).toMatchObject({
      success: true,
      data: {
        ...identifiedResult,
        lookupId: "lookup-test-1",
        file: {
          ...validStorageMetadata,
          url: "https://signed.example/image",
        },
        storageStatus: "stored",
      },
    });
    expect(response.body.data.confidence).toBeUndefined();
    expect(mockGeminiVisionModel.generateContent).toHaveBeenCalledTimes(1);
    const geminiRequest = mockGeminiVisionModel.generateContent.mock.calls[0][0];
    expect(geminiRequest.contents[0].parts[1].inlineData).toEqual({
      mimeType: "image/jpeg",
      data: jpeg.toString("base64"),
    });
    expect(geminiRequest.config.abortSignal).toBeInstanceOf(AbortSignal);
    expect(mockAdminDb.collection).toHaveBeenCalledWith("medicine_lookups");
    expect(mockHistoryRef.set).toHaveBeenCalledWith(expect.objectContaining({
      lookupId: "lookup-test-1",
      userId: "verified-user-123",
      filePath: validStorageMetadata.path,
      identifiedMedicine: "Example tablet",
      identificationStatus: "identified",
      medicineInfo: identifiedResult.medicineInfo,
      createdAt: "SERVER_TIMESTAMP",
    }));
    expect(mockServerTimestamp).toHaveBeenCalledTimes(1);
    expect(mockStorage.uploadFile).toHaveBeenCalledWith(
      "verified-user-123",
      expect.objectContaining({ mimetype: "image/jpeg", buffer: jpeg }),
      "medicine-images",
    );
  });

  test("uses the shared storage service by default without injecting a duplicate implementation", async () => {
    const response = await attachImage(request(app).post("/api/medicine/identify"));

    expect(response.status).toBe(200);
    expect(mockStorage.uploadFile).toHaveBeenCalledWith(
      "verified-user-123", expect.any(Object), "medicine-images",
    );
    expect(response.body.data.file.bucket).toBe("ArogyaVaani-files");
  });

  test.each([
    ["uncertain", "", { identificationStatus: "uncertain", identifiedMedicine: "", medicineInfo: {} }],
    ["not_medicine", "", { identificationStatus: "not_medicine", identifiedMedicine: "", medicineInfo: {} }],
  ])("returns the %s outcome and saves it without a score", async (status, _name, result) => {
    mockGeminiVisionModel.generateContent.mockResolvedValue({ text: JSON.stringify({
      identificationStatus: status,
      identifiedMedicine: "model guess that must be hidden",
      medicineInfo: { unsupported: "model guess" },
    }) });

    const response = await attachImage(
      request(makeAuthenticatedMedicineApp()).post("/api/medicine/identify"),
    );

    expect(response.status).toBe(200);
    expect(response.body.data).toMatchObject(result);
    expect(response.body.data.confidence).toBeUndefined();
    expect(mockHistoryRef.set).toHaveBeenCalledWith(expect.objectContaining(result));
  });

  test("rejects malformed Gemini output and does not save history", async () => {
    mockGeminiVisionModel.generateContent.mockResolvedValue({ text: "not JSON" });

    const response = await attachImage(
      request(makeAuthenticatedMedicineApp()).post("/api/medicine/identify"),
    );

    expect(response.status).toBe(502);
    expect(response.body.error.code).toBe("MEDICINE_ANALYSIS_INVALID");
    expect(mockHistoryRef.set).not.toHaveBeenCalled();
  });

  test("rejects confidence scores and other unexpected Gemini fields", async () => {
    mockGeminiVisionModel.generateContent.mockResolvedValue({
      text: JSON.stringify({ ...identifiedResult, confidence: 0.99 }),
    });

    const response = await attachImage(
      request(makeAuthenticatedMedicineApp()).post("/api/medicine/identify"),
    );

    expect(response.status).toBe(502);
    expect(response.body.error.code).toBe("MEDICINE_ANALYSIS_INVALID");
    expect(mockHistoryRef.set).not.toHaveBeenCalled();
  });

  test("handles Gemini failures without writing history", async () => {
    mockGeminiVisionModel.generateContent.mockRejectedValue(new Error("provider unavailable"));

    const response = await attachImage(
      request(makeAuthenticatedMedicineApp()).post("/api/medicine/identify"),
    );

    expect(response.status).toBe(502);
    expect(response.body.error.code).toBe("MEDICINE_ANALYSIS_FAILED");
    expect(mockHistoryRef.set).not.toHaveBeenCalled();
  });

  test("propagates cancellation to Gemini and avoids a history write", async () => {
    const router = createMedicineRouter({ deadlineMs: 20 });
    mockGeminiVisionModel.generateContent.mockImplementation(({ config }) => new Promise((resolve, reject) => {
      config.abortSignal.addEventListener("abort", () => {
        reject(config.abortSignal.reason || new Error("aborted"));
      }, { once: true });
    }));

    const response = await attachImage(
      request(makeAuthenticatedMedicineApp(router)).post("/api/medicine/identify"),
    );

    expect(response.status).toBe(502);
    expect(response.body.error.code).toBe("MEDICINE_ANALYSIS_FAILED");
    expect(mockGeminiVisionModel.generateContent.mock.calls[0][0].config.abortSignal.aborted).toBe(true);
    expect(mockHistoryRef.set).not.toHaveBeenCalled();
  });

  test("does no work when already disconnected before controller processing", async () => {
    const controller = createMedicineController({
      adminDb: mockAdminDb,
      geminiVisionModel: mockGeminiVisionModel,
    });
    const req = new EventEmitter();
    Object.assign(req, {
      aborted: true,
      user: { uid: "verified-user-123" },
      file: { mimetype: "image/jpeg", buffer: jpeg },
    });
    const res = new EventEmitter();
    Object.assign(res, {
      destroyed: false,
      writableEnded: false,
      writableFinished: false,
      status: jest.fn(() => res),
      json: jest.fn(() => res),
    });

    await controller.identifyMedicine(req, res);

    expect(mockGeminiVisionModel.generateContent).not.toHaveBeenCalled();
    expect(mockAdminDb.collection).not.toHaveBeenCalled();
    expect(res.status).not.toHaveBeenCalled();
  });

  test("cancels Gemini and skips history after a real client disconnect", async () => {
    let startedResolve;
    const started = new Promise((resolve) => { startedResolve = resolve; });
    let analysisSignal;
    mockGeminiVisionModel.generateContent.mockImplementation(({ config }) => {
      analysisSignal = config.abortSignal;
      startedResolve();
      return new Promise(() => {});
    });

    const server = app.listen(0, "127.0.0.1");
    await new Promise((resolve) => server.once("listening", resolve));
    const boundary = "medicine-disconnect-test-boundary";
    const body = Buffer.concat([
      Buffer.from(`--${boundary}\r\nContent-Disposition: form-data; name="file"; filename="medicine.jpg"\r\nContent-Type: image/jpeg\r\n\r\n`),
      jpeg,
      Buffer.from(`\r\n--${boundary}--\r\n`),
    ]);
    const clientRequest = http.request({
      hostname: "127.0.0.1",
      port: server.address().port,
      method: "POST",
      path: "/api/medicine/identify",
      headers: {
        Authorization: "Bearer valid-firebase-token",
        "Content-Type": `multipart/form-data; boundary=${boundary}`,
        "Content-Length": body.length,
      },
    });
    clientRequest.on("error", () => {});
    clientRequest.end(body);

    try {
      await started;
      clientRequest.destroy();
      await new Promise((resolve, reject) => {
        const timer = setTimeout(() => reject(new Error("disconnect was not observed")), 1000);
        analysisSignal.addEventListener("abort", () => {
          clearTimeout(timer);
          resolve();
        }, { once: true });
      });

      expect(analysisSignal.aborted).toBe(true);
      expect(mockHistoryRef.set).not.toHaveBeenCalled();
      expect(mockAdminDb.collection).not.toHaveBeenCalled();
    } finally {
      const serverClosed = new Promise((resolve) => server.close(resolve));
      server.closeAllConnections?.();
      await serverClosed;
    }
  });

  test("does not begin upload parsing or analysis without authentication", async () => {
    const response = await request(makeAuthenticatedMedicineApp())
      .post("/api/medicine/identify");

    expect(response.status).toBe(401);
    expect(mockAdminAuth.verifyIdToken).not.toHaveBeenCalled();
    expect(mockGeminiVisionModel.generateContent).not.toHaveBeenCalled();
    expect(mockHistoryRef.set).not.toHaveBeenCalled();
  });

  test("rejects an invalid image signature before Gemini", async () => {
    const response = await attachImage(
      request(makeAuthenticatedMedicineApp()).post("/api/medicine/identify"),
      Buffer.from("not an image"),
    );

    expect(response.status).toBe(415);
    expect(response.body.error.code).toBe("INVALID_IMAGE_CONTENT");
    expect(mockGeminiVisionModel.generateContent).not.toHaveBeenCalled();
  });

  test("rejects oversized uploads before Gemini", async () => {
    const response = await attachImage(
      request(makeAuthenticatedMedicineApp()).post("/api/medicine/identify"),
      Buffer.alloc(5 * 1024 * 1024 + 1, 1),
      "image/png",
    );

    expect(response.status).toBe(413);
    expect(response.body.error.code).toBe("IMAGE_TOO_LARGE");
    expect(mockGeminiVisionModel.generateContent).not.toHaveBeenCalled();
  });

  test("reports shared storage upload failures and does not call Gemini", async () => {
    const storageService = makeStorageService({
      uploadFile: jest.fn().mockRejectedValue(new Error("storage offline")),
    });
    const response = await attachImage(
      request(makeAuthenticatedMedicineApp(createMedicineRouter({ storageService })))
        .post("/api/medicine/identify"),
    );

    expect(response.status).toBe(502);
    expect(response.body.error.code).toBe("MEDICINE_IMAGE_UPLOAD_FAILED");
    expect(storageService.uploadFile).toHaveBeenCalledWith(
      "verified-user-123",
      expect.objectContaining({ mimetype: "image/jpeg" }),
      "medicine-images",
    );
    expect(mockGeminiVisionModel.generateContent).not.toHaveBeenCalled();
    expect(mockAdminDb.collection).not.toHaveBeenCalled();
  });

  test("rejects invalid storage metadata and never deletes a foreign user's path", async () => {
    const storageService = makeStorageService({
      uploadFile: jest.fn().mockResolvedValue({
        ...validStorageMetadata,
        path: "medicine-images/another-user/123e4567-e89b-42d3-a456-426614174000",
      }),
    });
    const response = await attachImage(
      request(makeAuthenticatedMedicineApp(createMedicineRouter({ storageService })))
        .post("/api/medicine/identify"),
    );

    expect(response.status).toBe(502);
    expect(response.body.error.code).toBe("MEDICINE_STORAGE_INVALID_RESPONSE");
    expect(storageService.deleteFile).not.toHaveBeenCalled();
    expect(mockGeminiVisionModel.generateContent).not.toHaveBeenCalled();
    expect(mockHistoryRef.set).not.toHaveBeenCalled();
  });

  test("reports Firestore write failures and cleans up a stored image by UID", async () => {
    mockHistoryRef.set.mockRejectedValueOnce(new Error("Firestore unavailable"));
    const storageService = makeStorageService();
    const response = await attachImage(
      request(makeAuthenticatedMedicineApp(createMedicineRouter({ storageService })))
        .post("/api/medicine/identify"),
    );

    expect(response.status).toBe(502);
    expect(response.body.error.code).toBe("MEDICINE_HISTORY_SAVE_FAILED");
    expect(storageService.deleteFile).toHaveBeenCalledWith(
      "verified-user-123",
      validStorageMetadata.path,
    );
  });

  test("does not mask Gemini failure when storage cleanup also fails", async () => {
    mockGeminiVisionModel.generateContent.mockRejectedValue(new Error("provider unavailable"));
    const storageService = makeStorageService({
      deleteFile: jest.fn().mockRejectedValue(new Error("storage cleanup offline")),
    });
    const response = await attachImage(
      request(makeAuthenticatedMedicineApp(createMedicineRouter({ storageService })))
        .post("/api/medicine/identify"),
    );

    expect(response.status).toBe(502);
    expect(response.body.error.code).toBe("MEDICINE_ANALYSIS_FAILED");
    expect(storageService.deleteFile).toHaveBeenCalledWith(
      "verified-user-123",
      validStorageMetadata.path,
    );
    expect(mockHistoryRef.set).not.toHaveBeenCalled();
  });
});

describe("GET /api/medicine/history", () => {
  test("returns own records with signed image URLs and skips invalid or foreign data", async () => {
    const validDate = new Date("2026-12-08T10:00:00.000Z");
    mockGet.mockResolvedValue({
      docs: [
        {
          id: "valid-record",
          data: () => ({
            lookupId: "valid-record",
            userId: "verified-user-123",
            filePath: validStorageMetadata.path,
            identificationStatus: "identified",
            identifiedMedicine: "Example tablet",
            medicineInfo: { strength: "10 mg" },
            disclaimer: "Verify with a pharmacist.",
            createdAt: { toDate: () => validDate },
          }),
        },
        {
          id: "foreign-record",
          data: () => ({
            userId: "another-user",
            identificationStatus: "identified",
            identifiedMedicine: "Private medicine",
            medicineInfo: {},
            disclaimer: "Private",
            createdAt: { toDate: () => validDate },
          }),
        },
        {
          id: "invalid-record",
          data: () => ({ userId: "verified-user-123", identificationStatus: "unknown" }),
        },
      ],
    });

    const storageService = makeStorageService();
    const response = await request(makeAuthenticatedMedicineApp(
      createMedicineRouter({ storageService }),
    ))
      .get("/api/medicine/history")
      .set("Authorization", "Bearer valid-firebase-token");

    expect(response.status).toBe(200);
    expect(response.body.data).toHaveLength(1);
    expect(response.body.data[0]).toMatchObject({
      lookupId: "valid-record",
      userId: "verified-user-123",
      filePath: validStorageMetadata.path,
      imageUrl: "https://signed.example/image",
      createdAt: validDate.toISOString(),
    });
    expect(response.body.data[0].identifiedMedicine).toBe("Example tablet");
    expect(mockWhere).toHaveBeenCalledWith("userId", "==", "verified-user-123");
    expect(mockOrderBy).toHaveBeenCalledWith("createdAt", "desc");
    expect(mockLimit).toHaveBeenCalledWith(30);
    expect(storageService.generateSignedUrl).toHaveBeenCalledWith(
      "verified-user-123", validStorageMetadata.path,
    );
  });

  test("rejects history requests without authentication", async () => {
    const response = await request(makeAuthenticatedMedicineApp())
      .get("/api/medicine/history");

    expect(response.status).toBe(401);
    expect(mockAdminDb.collection).not.toHaveBeenCalled();
  });
});
