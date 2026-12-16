const express = require("express");
const request = require("supertest");

// Mock Firebase Admin
jest.mock("../src/services/firebaseAdmin", () => ({
    adminAuth: {
        verifyIdToken: jest.fn(),
    },
    adminDb: {
        collection: jest.fn(),
    },
}));

const { adminAuth, adminDb } = require("../src/services/firebaseAdmin");
const recordsRoutes = require("../src/routes/recordsRoutes");

// Mock Firestore document operations
const mockGet = jest.fn();
const mockSet = jest.fn();
const mockDoc = jest.fn(() => ({
    get: mockGet,
    set: mockSet,
}));

// Express test application
const app = express();
app.use(express.json());
app.use("/api/records", recordsRoutes);

describe("Health Profile Routes", () => {

    const TEST_UID = "test-user-123";
    const PROFILE_URL = "/api/records/profile";

    beforeEach(() => {
        jest.clearAllMocks();

        adminAuth.verifyIdToken.mockResolvedValue({
            uid: TEST_UID,
            email: "test@example.com",
            email_verified: true,
        });

        adminDb.collection.mockReturnValue({
            doc: mockDoc,
        });

        mockGet.mockResolvedValue({
            exists: false,
            data: () => undefined,
        });

        mockSet.mockResolvedValue(undefined);
    });

    // ------------------------------------------
    // AUTHENTICATION TESTS
    // ------------------------------------------

    test("should reject requests without authentication", async () => {
        const response = await request(app).get(PROFILE_URL);

        expect(response.status).toBe(401);
        expect(response.body.success).toBe(false);
        expect(mockGet).not.toHaveBeenCalled();
    });

    test("should reject invalid Firebase tokens", async () => {
        adminAuth.verifyIdToken.mockRejectedValue({
            code: "auth/invalid-id-token",
        });

        const response = await request(app)
            .get(PROFILE_URL)
            .set("Authorization", "Bearer invalid-token");

        expect(response.status).toBe(401);
        expect(response.body.error.code).toBe("AUTH_TOKEN_INVALID");
        expect(mockGet).not.toHaveBeenCalled();
    });

    // ------------------------------------------
    // GET PROFILE TESTS
    // ------------------------------------------

    test("should return an empty default profile for a new user", async () => {
        const response = await request(app)
            .get(PROFILE_URL)
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(200);
        expect(response.body.success).toBe(true);

        expect(response.body.profile).toEqual({
            userId: TEST_UID,
            bloodGroup: "",
            height: null,
            weight: null,
            allergies: [],
            existingConditions: [],
            currentMedications: [],
        });

        expect(adminDb.collection).toHaveBeenCalledWith("health_profiles");
        expect(mockDoc).toHaveBeenCalledWith(TEST_UID);
    });

    test("should return an existing health profile", async () => {
        const existingProfile = {
            userId: TEST_UID,
            bloodGroup: "O+",
            height: 175,
            weight: 70,
            allergies: ["Dust"],
            existingConditions: ["Asthma"],
            currentMedications: ["Medicine A"],
        };

        mockGet.mockResolvedValue({
            exists: true,
            data: () => existingProfile,
        });

        const response = await request(app)
            .get(PROFILE_URL)
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(200);
        expect(response.body.profile).toEqual(existingProfile);
    });

    test("should handle Firestore errors while fetching a profile", async () => {
        mockGet.mockRejectedValue(new Error("Firestore unavailable"));

        const response = await request(app)
            .get(PROFILE_URL)
            .set("Authorization", "Bearer valid-token");

        expect(response.status).toBe(500);
        expect(response.body.error.code).toBe("HEALTH_PROFILE_FETCH_FAILED");
    });

    // ------------------------------------------
    // UPDATE PROFILE TESTS
    // ------------------------------------------

    test("should successfully create a health profile", async () => {
        const profileData = {
            bloodGroup: "A+",
            height: 175,
            weight: 70,
            allergies: ["Dust", "Pollen"],
            existingConditions: ["Asthma"],
            currentMedications: ["Medicine A"],
        };

        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send(profileData);

        expect(response.status).toBe(200);
        expect(response.body.success).toBe(true);
        expect(response.body.message).toBe(
            "Health profile updated successfully."
        );

        expect(response.body.profile).toMatchObject({
            userId: TEST_UID,
            ...profileData,
        });

        expect(response.body.profile.createdAt).toEqual(expect.any(String));
        expect(response.body.profile.updatedAt).toEqual(expect.any(String));

        expect(mockSet).toHaveBeenCalledTimes(1);
        expect(mockSet).toHaveBeenCalledWith(response.body.profile);
    });

    test("should trim whitespace from list fields", async () => {
        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                allergies: ["  Dust  ", " Pollen "],
                existingConditions: [" Asthma "],
            });

        expect(response.status).toBe(200);

        expect(response.body.profile.allergies).toEqual([
            "Dust",
            "Pollen",
        ]);

        expect(response.body.profile.existingConditions).toEqual([
            "Asthma",
        ]);
    });

    test("should preserve existing fields during a partial update", async () => {
        const existingProfile = {
            userId: TEST_UID,
            bloodGroup: "B+",
            height: 180,
            weight: 75,
            allergies: ["Dust"],
            existingConditions: ["Asthma"],
            currentMedications: ["Medicine A"],
            createdAt: "2026-01-01T00:00:00.000Z",
        };

        mockGet.mockResolvedValue({
            exists: true,
            data: () => existingProfile,
        });

        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                weight: 80,
            });

        expect(response.status).toBe(200);

        expect(response.body.profile).toMatchObject({
            userId: TEST_UID,
            bloodGroup: "B+",
            height: 180,
            weight: 80,
            allergies: ["Dust"],
            existingConditions: ["Asthma"],
            currentMedications: ["Medicine A"],
            createdAt: existingProfile.createdAt,
        });
    });

    test("should overwrite a client-supplied userId with authenticated UID", async () => {
        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                userId: "another-user",
                bloodGroup: "AB+",
            });

        expect(response.status).toBe(200);
        expect(response.body.profile.userId).toBe(TEST_UID);
    });

    // ------------------------------------------
    // VALIDATION TESTS
    // ------------------------------------------

    test("should reject unsupported fields", async () => {
        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                bloodGroup: "A+",
                admin: true,
            });

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe("INVALID_FIELDS");
        expect(mockSet).not.toHaveBeenCalled();
    });

    test("should reject an invalid blood group", async () => {
        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                bloodGroup: "X+",
            });

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe("INVALID_BLOOD_GROUP");
        expect(mockSet).not.toHaveBeenCalled();
    });

    test.each([
        ["height", -10],
        ["height", 301],
        ["height", "175"],
        ["weight", -5],
        ["weight", 1001],
        ["weight", "70"],
    ])("should reject invalid %s value: %s", async (field, value) => {
        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                [field]: value,
            });

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe("INVALID_MEASUREMENT");
        expect(mockSet).not.toHaveBeenCalled();
    });

    test("should accept null height and weight", async () => {
        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                height: null,
                weight: null,
            });

        expect(response.status).toBe(200);
        expect(response.body.profile.height).toBeNull();
        expect(response.body.profile.weight).toBeNull();
    });

    test.each([
        ["allergies", "not-an-array"],
        ["allergies", [""]],
        ["existingConditions", [123]],
        ["currentMedications", ["a".repeat(201)]],
    ])("should reject invalid list field %s", async (field, value) => {
        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                [field]: value,
            });

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe("INVALID_LIST_FIELD");
        expect(mockSet).not.toHaveBeenCalled();
    });

    test("should reject list fields containing more than 100 entries", async () => {
        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                allergies: Array(101).fill("Dust"),
            });

        expect(response.status).toBe(400);
        expect(response.body.error.code).toBe("INVALID_LIST_FIELD");
    });

    // ------------------------------------------
    // FIRESTORE ERROR TEST
    // ------------------------------------------

    test("should handle Firestore errors while updating a profile", async () => {
        mockSet.mockRejectedValue(new Error("Firestore unavailable"));

        const response = await request(app)
            .put(PROFILE_URL)
            .set("Authorization", "Bearer valid-token")
            .send({
                bloodGroup: "O+",
            });

        expect(response.status).toBe(500);
        expect(response.body.error.code).toBe("HEALTH_PROFILE_UPDATE_FAILED");
    });

});
