const express = require("express");
const request = require("supertest");

jest.mock("../src/services/firebaseAdmin", () => ({
    adminAuth: {
        verifyIdToken: jest.fn(),
    },
    adminDb: {
        collection: jest.fn(),
    },
}));

jest.mock("../src/services/supabaseService", () => ({
    uploadFile: jest.fn(),
    deleteFile: jest.fn(),
}));

const { adminAuth, adminDb } =
    require("../src/services/firebaseAdmin");

const { uploadFile, deleteFile } =
    require("../src/services/supabaseService");

const recordsRoutes = require("../src/routes/recordsRoutes");

const app = express();

app.use(express.json());
app.use("/api/records", recordsRoutes);

const UID = "test-user-123";
const RECORD_ID = "record-123";
const FILE_PATH =
    "medical-records/test-user-123/12345678-1234-4234-8234-123456789abc";

let mockGet;
let mockSet;
let mockDelete;
let mockWhere;
let mockDoc;
let mockRecordSnapshot;

describe("Medical Record Routes", () => {
    beforeEach(() => {
        jest.clearAllMocks();

        mockGet = jest.fn();
        mockSet = jest.fn().mockResolvedValue(undefined);
        mockDelete = jest.fn().mockResolvedValue(undefined);

        mockRecordSnapshot = {
            exists: true,
            data: () => ({
                userId: UID,
                title: "Blood Test",
                recordType: "Lab Report",
                description: "Annual blood test",
                documentUrl: "",
            }),
        };

        mockGet.mockResolvedValue(mockRecordSnapshot);

        const createRef = {
            id: RECORD_ID,
            set: mockSet,
        };

        const deleteRef = {
            get: mockGet,
            delete: mockDelete,
        };

        mockDoc = jest.fn((id) => {
            return id ? deleteRef : createRef;
        });

        mockWhere = jest.fn().mockReturnValue({
            get: jest.fn().mockResolvedValue({
                docs: [
                    {
                        id: RECORD_ID,
                        data: () => ({
                            userId: UID,
                            title: "Blood Test",
                            recordType: "Lab Report",
                            createdAt: "2026-12-20T10:00:00.000Z",
                        }),
                    },
                ],
            }),
        });

        adminDb.collection.mockReturnValue({
            where: mockWhere,
            doc: mockDoc,
        });

        adminAuth.verifyIdToken.mockResolvedValue({
            uid: UID,
            email: "test@example.com",
        });

        uploadFile.mockResolvedValue({
            fileId: "12345678-1234-4234-8234-123456789abc",
            path: FILE_PATH,
            bucket: "ArogyaVaani-files",
        });

        deleteFile.mockResolvedValue({
            path: FILE_PATH,
            deleted: true,
        });
    });

    // ------------------------------------------
    // AUTHENTICATION
    // ------------------------------------------

    test("should reject requests without authentication", async () => {
        const response = await request(app)
            .get("/api/records");

        expect(response.status).toBe(401);
    });

    test("should reject an invalid Firebase token", async () => {
        adminAuth.verifyIdToken.mockRejectedValue(
            new Error("Invalid token")
        );

        const response = await request(app)
            .get("/api/records")
            .set("Authorization", "Bearer invalid-token");

        expect(response.status).toBe(401);
    });

    // ------------------------------------------
    // GET MEDICAL RECORDS
    // ------------------------------------------

    test("should return authenticated user's records", async () => {
        const response = await request(app)
            .get("/api/records")
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(200);
        expect(response.body.success).toBe(true);
        expect(response.body.records).toHaveLength(1);
        expect(response.body.records[0].id).toBe(RECORD_ID);

        expect(mockWhere).toHaveBeenCalledWith(
            "userId",
            "==",
            UID
        );
    });

    test("should handle Firestore errors while fetching records", async () => {
        adminDb.collection.mockImplementation(() => ({
            where: jest.fn().mockReturnValue({
                get: jest.fn().mockRejectedValue(
                    new Error("Firestore unavailable")
                ),
            }),
        }));

        const response = await request(app)
            .get("/api/records")
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(500);
        expect(response.body.error.code).toBe(
            "RECORDS_FETCH_FAILED"
        );
    });

    // ------------------------------------------
    // CREATE MEDICAL RECORD
    // ------------------------------------------

    test("should create a medical record successfully", async () => {
        const response = await request(app)
            .post("/api/records")
            .set("Authorization", "Bearer valid-token")
            .send({
                title: " Blood Test ",
                recordType: " Lab Report ",
                description: " Annual checkup ",
                recordDate: "2026-12-20",
            });

        expect(response.status).toBe(201);
        expect(response.body.success).toBe(true);
        expect(response.body.id).toBe(RECORD_ID);

        expect(mockSet).toHaveBeenCalledWith(
            expect.objectContaining({
                userId: UID,
                title: "Blood Test",
                recordType: "Lab Report",
                description: "Annual checkup",
            })
        );
    });

    test("should ignore a client-supplied userId", async () => {
        const response = await request(app)
            .post("/api/records")
            .set("Authorization", "Bearer valid-token")
            .send({
                userId: "another-user",
                title: "Blood Test",
                recordType: "Lab Report",
            });

        expect(response.status).toBe(201);

        expect(mockSet).toHaveBeenCalledWith(
            expect.objectContaining({
                userId: UID,
            })
        );
    });

    test("should reject a missing title", async () => {
        const response = await request(app)
            .post("/api/records")
            .set("Authorization", "Bearer valid-token")
            .send({
                recordType: "Lab Report",
            });

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe("INVALID_TITLE");
        expect(mockSet).not.toHaveBeenCalled();
    });

    test("should reject a missing record type", async () => {
        const response = await request(app)
            .post("/api/records")
            .set("Authorization", "Bearer valid-token")
            .send({
                title: "Blood Test",
            });

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe(
            "INVALID_RECORD_TYPE"
        );
    });

    test("should reject an invalid record date", async () => {
        const response = await request(app)
            .post("/api/records")
            .set("Authorization", "Bearer valid-token")
            .send({
                title: "Blood Test",
                recordType: "Lab Report",
                recordDate: "invalid-date",
            });

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe(
            "INVALID_RECORD_DATE"
        );
    });

    // ------------------------------------------
// DOCUMENT PATH SECURITY
// ------------------------------------------

test("should reject another user's document path", async () => {
    const response = await request(app)
        .post("/api/records")
        .set("Authorization", "Bearer valid-token")
        .send({
            title: "Blood Test",
            recordType: "Lab Report",
            documentUrl:
                "medical-records/another-user/12345678-1234-4234-8234-123456789abc",
        });

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe("INVALID_DOCUMENT_PATH");
    expect(mockSet).not.toHaveBeenCalled();
});

test("should reject an invalid document UUID", async () => {
    const response = await request(app)
        .post("/api/records")
        .set("Authorization", "Bearer valid-token")
        .send({
            title: "Blood Test",
            recordType: "Lab Report",
            documentUrl: "medical-records/test-user-123/invalid-id",
        });

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe("INVALID_DOCUMENT_PATH");
    expect(mockSet).not.toHaveBeenCalled();
});

test("should reject an incorrect storage folder", async () => {
    const response = await request(app)
        .post("/api/records")
        .set("Authorization", "Bearer valid-token")
        .send({
            title: "Blood Test",
            recordType: "Lab Report",
            documentUrl:
                "medicine-images/test-user-123/12345678-1234-4234-8234-123456789abc",
        });

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe("INVALID_DOCUMENT_PATH");
    expect(mockSet).not.toHaveBeenCalled();
});

test("should accept a valid document path belonging to the authenticated user", async () => {
    const response = await request(app)
        .post("/api/records")
        .set("Authorization", "Bearer valid-token")
        .send({
            title: "Blood Test",
            recordType: "Lab Report",
            documentUrl: FILE_PATH,
        });

    expect(response.status).toBe(201);

    expect(mockSet).toHaveBeenCalledWith(
        expect.objectContaining({
            userId: UID,
            documentUrl: FILE_PATH,
        })
    );
});
    // ------------------------------------------
    // DOCUMENT UPLOAD
    // ------------------------------------------

    test("should upload an authenticated medical PDF using document field", async () => {
        const pdfBuffer = Buffer.from(
            "%PDF-1.4\nSample medical document"
        );

        const response = await request(app)
            .post("/api/records/documents")
            .set("Authorization", "Bearer valid-token")
            .attach("document", pdfBuffer, {
                filename: "medical-report.pdf",
                contentType: "application/pdf",
            });

        expect(response.status).toBe(201);
        expect(response.body.success).toBe(true);
        expect(response.body.documentUrl).toBe(FILE_PATH);

        expect(uploadFile).toHaveBeenCalledWith(
            UID,
            expect.objectContaining({
                mimetype: "application/pdf",
            }),
            "medical-records"
        );
    });

    test("should reject document upload without authentication", async () => {
        const response = await request(app)
            .post("/api/records/documents");

        expect(response.status).toBe(401);
        expect(uploadFile).not.toHaveBeenCalled();
    });

    test("should reject document upload without a file", async () => {
        const response = await request(app)
            .post("/api/records/documents")
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe("FILE_REQUIRED");
        expect(uploadFile).not.toHaveBeenCalled();
    });

    // ------------------------------------------
    // DELETE MEDICAL RECORD
    // ------------------------------------------

    test("should delete an authenticated user's record", async () => {
        const response = await request(app)
            .delete(`/api/records/${RECORD_ID}`)
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(200);
        expect(mockDelete).toHaveBeenCalledTimes(1);
        expect(deleteFile).not.toHaveBeenCalled();
    });

    test("should reject deletion of another user's record", async () => {
        mockRecordSnapshot.data = () => ({
            userId: "another-user",
            title: "Private Record",
            documentUrl: FILE_PATH,
        });

        const response = await request(app)
            .delete(`/api/records/${RECORD_ID}`)
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(403);

        // Neither storage nor Firestore should be modified.
        expect(deleteFile).not.toHaveBeenCalled();
        expect(mockDelete).not.toHaveBeenCalled();
    });

    test("should return 404 when the record does not exist", async () => {
        mockRecordSnapshot.exists = false;

        const response = await request(app)
            .delete(`/api/records/${RECORD_ID}`)
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(404);
        expect(deleteFile).not.toHaveBeenCalled();
        expect(mockDelete).not.toHaveBeenCalled();
    });

    test("should delete attachment before deleting Firestore record", async () => {
        mockRecordSnapshot.data = () => ({
            userId: UID,
            title: "Blood Test",
            documentUrl: FILE_PATH,
        });

        const response = await request(app)
            .delete(`/api/records/${RECORD_ID}`)
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(200);

        expect(deleteFile).toHaveBeenCalledWith(
            UID,
            FILE_PATH
        );

        expect(mockDelete).toHaveBeenCalledTimes(1);

        expect(
            deleteFile.mock.invocationCallOrder[0]
        ).toBeLessThan(
            mockDelete.mock.invocationCallOrder[0]
        );
    });

    test("should preserve Firestore record when storage deletion fails", async () => {
        mockRecordSnapshot.data = () => ({
            userId: UID,
            title: "Blood Test",
            documentUrl: FILE_PATH,
        });

        deleteFile.mockRejectedValue(
            new Error("Supabase unavailable")
        );

        const response = await request(app)
            .delete(`/api/records/${RECORD_ID}`)
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(500);
        expect(mockDelete).not.toHaveBeenCalled();
    });
});