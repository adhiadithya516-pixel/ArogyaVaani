
// Mock Firebase before importing the controller
jest.mock("../src/services/firebaseAdmin", () => ({
  adminDb: {
    collection: jest.fn(),
  },
}));

const { adminDb } = require("../src/services/firebaseAdmin");
const {
  createReminder,
  getReminders,  
  getTodayReminders,
  getMedicationLogs,
  updateReminder,
  deleteReminder,
  logMedication,
} = require("../src/controllers/reminderController");

describe("Reminder Controller", () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  describe("createReminder", () => {
    test("should create a medication reminder successfully", async () => {
      const mockAdd = jest.fn().mockResolvedValue({
        id: "med123",
      });

      adminDb.collection.mockReturnValue({
        add: mockAdd,
      });

      const req = {
        user: { uid: "user123" },
        body: {
          medicineName: "Paracetamol",
          dosage: "500mg",
          frequency: "once_daily",
          times: ["09:00"],
          startDate: "2026-12-08",
        },
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await createReminder(req, res);

      expect(adminDb.collection).toHaveBeenCalledWith("medications");
      expect(mockAdd).toHaveBeenCalled();
      expect(res.status).toHaveBeenCalledWith(201);
      expect(res.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
          data: expect.objectContaining({
            id: "med123",
          }),
        })
      );
    });

    test("should reject invalid medication data", async () => {
      const req = {
        user: { uid: "user123" },
        body: {},
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await createReminder(req, res);

      expect(res.status).toHaveBeenCalledWith(400);
      expect(res.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
        })
      );
      expect(adminDb.collection).not.toHaveBeenCalled();
    });
  });

  describe("getReminders", () => {
    test("should return the user's medication reminders", async () => {
      const mockDocs = [
        {
          id: "med123",
          data: () => ({
            medicineName: "Paracetamol",
            dosage: "500mg",
          }),
        },
      ];

      const mockGet = jest.fn().mockResolvedValue({
        docs: mockDocs,
      });

      const mockWhere = jest.fn().mockReturnValue({
        get: mockGet,
      });

      adminDb.collection.mockReturnValue({
        where: mockWhere,
      });

      const req = {
        user: { uid: "user123" },
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await getReminders(req, res);

      expect(adminDb.collection).toHaveBeenCalledWith("medications");
      expect(mockWhere).toHaveBeenCalledWith(
        "userId",
        "==",
        "user123"
      );
      expect(res.status).toHaveBeenCalledWith(200);
      expect(res.json).toHaveBeenCalledWith({
        success: true,
        data: {
          medications: [
            {
              id: "med123",
              medicineName: "Paracetamol",
              dosage: "500mg",
            },
          ],
        },
      });
    });
  });
     describe("updateReminder", () => {
    test("should update a medication reminder successfully", async () => {
      const existingMedication = {
        userId: "user123",
        medicineName: "Paracetamol",
        dosage: "500mg",
        frequency: "once_daily",
        times: ["09:00"],
        startDate: "2026-12-08",
      };

      const mockUpdate = jest.fn().mockResolvedValue();

      const mockGet = jest.fn().mockResolvedValue({
        exists: true,
        data: () => existingMedication,
      });

      const mockDoc = jest.fn().mockReturnValue({
        get: mockGet,
        update: mockUpdate,
      });

      adminDb.collection.mockReturnValue({
        doc: mockDoc,
      });

      const req = {
        params: { id: "med123" },
        user: { uid: "user123" },
        body: {
          dosage: "650mg",
        },
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await updateReminder(req, res);

      expect(mockDoc).toHaveBeenCalledWith("med123");
      expect(mockUpdate).toHaveBeenCalledWith(
        expect.objectContaining({
          dosage: "650mg",
        })
      );
      expect(res.status).toHaveBeenCalledWith(200);
      expect(res.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
        })
      );
    });
  });
  describe("deleteReminder", () => {
    test("should delete a medication reminder successfully", async () => {
      const existingMedication = {
        userId: "user123",
        medicineName: "Paracetamol",
        dosage: "500mg",
      };

      const mockDelete = jest.fn().mockResolvedValue();

      const mockGet = jest.fn().mockResolvedValue({
        exists: true,
        data: () => existingMedication,
      });

      const mockDoc = jest.fn().mockReturnValue({
        get: mockGet,
        delete: mockDelete,
      });

      adminDb.collection.mockReturnValue({
        doc: mockDoc,
      });

      const req = {
        params: { id: "med123" },
        user: { uid: "user123" },
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await deleteReminder(req, res);

      expect(mockDoc).toHaveBeenCalledWith("med123");
      expect(mockDelete).toHaveBeenCalled();
      expect(res.status).toHaveBeenCalledWith(200);
      expect(res.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
        })
      );
    });
  });

  describe("logMedication", () => {
    test("should log a medication as taken successfully", async () => {
      const mockAdd = jest.fn().mockResolvedValue({
        id: "log123",
      });
      

      const mockGet = jest.fn().mockResolvedValue({
        exists: true,
        data: () => ({
          userId: "user123",
          medicineName: "Paracetamol",
        }),
      });

      const mockDoc = jest.fn().mockReturnValue({
        get: mockGet,
      });

      adminDb.collection.mockImplementation((name) => {
        if (name === "medications") {
          return { doc: mockDoc };
        }

        if (name === "medication_logs") {
          return { add: mockAdd };
        }
      });

      const req = {
        params: { id: "med123" },
        user: { uid: "user123" },
        body: {
          scheduledTime: "09:00",
          scheduledDate: "2026-12-09",
          status: "taken",
        },
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await logMedication(req, res);

      expect(mockAdd).toHaveBeenCalledWith(
        expect.objectContaining({
          userId: "user123",
          medicationId: "med123",
          scheduledTime: "09:00",
          scheduledDate: "2026-12-09",
          status: "taken",
          takenAt: expect.any(String),
        })
      );

      expect(res.status).toHaveBeenCalledWith(201);
      expect(res.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: true,
        })
      );
    });
        test("should reject an invalid medication status", async () => {
      const req = {
        params: { id: "med123" },
        user: { uid: "user123" },
        body: {
          scheduledTime: "09:00",
          scheduledDate: "2026-12-09",
          status: "pending",
        },
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await logMedication(req, res);

      expect(res.status).toHaveBeenCalledWith(400);
      expect(res.json).toHaveBeenCalledWith(
        expect.objectContaining({
          success: false,
        })
      );
    });
    test("should reject logging another user's medication", async () => {
  const mockGet = jest.fn().mockResolvedValue({
    exists: true,
    data: () => ({
      userId: "anotherUser",
      medicineName: "Paracetamol",
    }),
  });

  const mockDoc = jest.fn().mockReturnValue({
    get: mockGet,
  });

  adminDb.collection.mockReturnValue({
    doc: mockDoc,
  });

  const req = {
    params: { id: "med123" },
    user: { uid: "user123" },
    body: {
      scheduledTime: "09:00",
      scheduledDate: "2026-12-09",
      status: "taken",
    },
  };

  const res = {
    status: jest.fn().mockReturnThis(),
    json: jest.fn(),
  };

  await logMedication(req, res);

  expect(res.status).toHaveBeenCalledWith(403);
  expect(res.json).toHaveBeenCalledWith(
    expect.objectContaining({
      success: false,
    })
  );
});
  });

  describe("getTodayReminders", () => {
    test("should return only active medications scheduled for today", async () => {
      const today = new Intl.DateTimeFormat("en-CA", {
        timeZone: "Asia/Kolkata",
        year: "numeric",
        month: "2-digit",
        day: "2-digit",
      }).format(new Date());

      const mockGet = jest.fn().mockResolvedValue({
        docs: [
          {
            id: "med1",
            data: () => ({
              userId: "user123",
              medicineName: "Paracetamol",
              isActive: true,
              startDate: today,
              times: ["09:00"],
            }),
          },
          {
            id: "med2",
            data: () => ({
              userId: "user123",
              medicineName: "Old Medicine",
              isActive: false,
              startDate: today,
              times: ["10:00"],
            }),
          },
          {
            id: "med3",
            data: () => ({
              userId: "user123",
              medicineName: "Expired Medicine",
              isActive: true,
              startDate: "2026-01-01",
              endDate: "2026-01-02",
              times: ["11:00"],
            }),
          },
        ],
      });

      const mockWhere = jest.fn().mockReturnValue({
        get: mockGet,
      });

      adminDb.collection.mockReturnValue({
        where: mockWhere,
      });

      const req = {
        user: { uid: "user123" },
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await getTodayReminders(req, res);

      expect(mockWhere).toHaveBeenCalledWith(
        "userId",
        "==",
        "user123"
      );

      expect(res.status).toHaveBeenCalledWith(200);

      expect(res.json).toHaveBeenCalledWith({
        success: true,
        data: {
          date: today,
          medications: [
            expect.objectContaining({
              id: "med1",
              medicineName: "Paracetamol",
            }),
          ],
        },
      });
    });
  });
  describe("getMedicationLogs", () => {
    test("should return the user's medication logs filtered by date", async () => {
      const mockLogs = [
        {
          id: "log1",
          data: () => ({
            userId: "user123",
            medicationId: "med1",
            medicineName: "Paracetamol",
            scheduledDate: "2026-12-09",
            scheduledTime: "09:00",
            status: "taken",
          }),
        },
      ];

      const mockGet = jest.fn().mockResolvedValue({
        docs: mockLogs,
      });

      const mockWhere = jest.fn();

      const mockQuery = {
        where: mockWhere,
        get: mockGet,
      };

      mockWhere.mockReturnValue(mockQuery);

      adminDb.collection.mockReturnValue({
        where: mockWhere,
      });

      const req = {
        user: { uid: "user123" },
        query: { date: "2026-12-09" },
      };

      const res = {
        status: jest.fn().mockReturnThis(),
        json: jest.fn(),
      };

      await getMedicationLogs(req, res);

      expect(adminDb.collection).toHaveBeenCalledWith("medication_logs");

      expect(mockWhere).toHaveBeenNthCalledWith(
        1,
        "userId",
        "==",
        "user123"
      );

      expect(mockWhere).toHaveBeenNthCalledWith(
        2,
        "scheduledDate",
        "==",
        "2026-12-09"
      );

      expect(res.status).toHaveBeenCalledWith(200);

      expect(res.json).toHaveBeenCalledWith({
        success: true,
        data: {
          logs: [
            expect.objectContaining({
              id: "log1",
              status: "taken",
            }),
          ],
        },
      });
    });
  });
});