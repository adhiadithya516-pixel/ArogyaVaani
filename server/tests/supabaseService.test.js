const mockUpload = jest.fn();
const mockCreateSignedUrl = jest.fn();
const mockRemove = jest.fn();

const mockFrom = jest.fn(() => ({
    upload: mockUpload,
    createSignedUrl: mockCreateSignedUrl,
    remove: mockRemove,
}));

const mockCreateClient = jest.fn(() => ({
    storage: {
        from: mockFrom,
    },
}));

jest.mock("@supabase/supabase-js", () => ({
    createClient: mockCreateClient,
}));

const VALID_UID = "firebase-user-123";
const VALID_UUID = "550e8400-e29b-41d4-a716-446655440000";
const VALID_PATH = `medical-records/${VALID_UID}/${VALID_UUID}`;

function createPNGFile() {
    return {
        mimetype: "image/png",
        buffer: Buffer.from([
            0x89, 0x50, 0x4e, 0x47,
            0x0d, 0x0a, 0x1a, 0x0a,
            0x00, 0x00,
        ]),
    };
}

function loadService() {
    return require("../src/services/supabaseService");
}

describe("Supabase Storage Service", () => {
    let originalUrl;
    let originalSecret;

    beforeEach(() => {
        jest.resetModules();
        jest.clearAllMocks();

        originalUrl = process.env.SUPABASE_URL;
        originalSecret = process.env.SUPABASE_SECRET_KEY;

        process.env.SUPABASE_URL = "https://example.supabase.co";
        process.env.SUPABASE_SECRET_KEY = "test-secret-key";

        mockFrom.mockReturnValue({
            upload: mockUpload,
            createSignedUrl: mockCreateSignedUrl,
            remove: mockRemove,
        });

        mockCreateClient.mockReturnValue({
            storage: {
                from: mockFrom,
            },
        });
    });

    afterEach(() => {
        if (originalUrl === undefined) {
            delete process.env.SUPABASE_URL;
        } else {
            process.env.SUPABASE_URL = originalUrl;
        }

        if (originalSecret === undefined) {
            delete process.env.SUPABASE_SECRET_KEY;
        } else {
            process.env.SUPABASE_SECRET_KEY = originalSecret;
        }
    });

    test("loads service without initializing Supabase client", () => {
        loadService();

        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("throws when Supabase credentials are missing during upload", async () => {
        delete process.env.SUPABASE_URL;
        delete process.env.SUPABASE_SECRET_KEY;

        const { uploadFile } = loadService();

        await expect(
            uploadFile(VALID_UID, createPNGFile(), "medical-records")
        ).rejects.toThrow("Supabase environment variables are missing.");

        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("uploads a valid PNG file", async () => {
        mockUpload.mockResolvedValue({
            data: { path: VALID_PATH },
            error: null,
        });

        const { uploadFile, STORAGE_BUCKET } = loadService();

        const result = await uploadFile(
            VALID_UID,
            createPNGFile(),
            "medical-records"
        );

        expect(mockCreateClient).toHaveBeenCalledTimes(1);
        expect(mockFrom).toHaveBeenCalledWith(STORAGE_BUCKET);

        expect(mockUpload).toHaveBeenCalledWith(
            expect.stringMatching(
                /^medical-records\/firebase-user-123\//
            ),
            expect.any(Buffer),
            {
                contentType: "image/png",
                upsert: false,
            }
        );

        expect(result).toEqual({
            fileId: expect.any(String),
            path: VALID_PATH,
            bucket: STORAGE_BUCKET,
        });
    });

    test("rejects unsupported file types", async () => {
        const { uploadFile } = loadService();

        await expect(
            uploadFile(
                VALID_UID,
                {
                    mimetype: "text/plain",
                    buffer: Buffer.from("test"),
                },
                "medical-records"
            )
        ).rejects.toThrow("Unsupported file type.");

        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("rejects invalid file signatures", async () => {
        const { uploadFile } = loadService();

        await expect(
            uploadFile(
                VALID_UID,
                {
                    mimetype: "image/png",
                    buffer: Buffer.from("not-a-real-png"),
                },
                "medical-records"
            )
        ).rejects.toThrow(
            "File content does not match its declared type."
        );

        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("rejects files larger than 5 MB", async () => {
        const { uploadFile } = loadService();

        const file = createPNGFile();
        file.buffer = Buffer.alloc(5 * 1024 * 1024 + 1);
        file.size = file.buffer.length;

        await expect(
            uploadFile(VALID_UID, file, "medical-records")
        ).rejects.toThrow("Invalid file size.");

        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("rejects invalid storage folders", async () => {
        const { uploadFile } = loadService();

        await expect(
            uploadFile(VALID_UID, createPNGFile(), "unknown-folder")
        ).rejects.toThrow("Invalid storage folder.");

        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("generates a signed URL with 60-second expiry", async () => {
        mockCreateSignedUrl.mockResolvedValue({
            data: { signedUrl: "https://example.com/signed-file" },
            error: null,
        });

        const { generateSignedUrl } = loadService();

        const result = await generateSignedUrl(
            VALID_UID,
            VALID_PATH
        );

        expect(mockCreateSignedUrl).toHaveBeenCalledWith(
            VALID_PATH,
            60
        );

        expect(result).toBe(
            "https://example.com/signed-file"
        );
    });

    test("rejects attempts to access another user's file", async () => {
        const { generateSignedUrl } = loadService();

        const anotherUsersPath =
            `medical-records/another-user/${VALID_UUID}`;

        await expect(
            generateSignedUrl(VALID_UID, anotherUsersPath)
        ).rejects.toThrow("Unauthorized file access.");

        expect(mockCreateSignedUrl).not.toHaveBeenCalled();
        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("rejects malformed storage paths", async () => {
        const { generateSignedUrl } = loadService();

        await expect(
            generateSignedUrl(VALID_UID, "medical-records/invalid")
        ).rejects.toThrow("Unauthorized file access.");

        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("deletes an authenticated user's file", async () => {
        mockRemove.mockResolvedValue({
            data: [{ name: VALID_PATH }],
            error: null,
        });

        const { deleteFile } = loadService();

        const result = await deleteFile(
            VALID_UID,
            VALID_PATH
        );

        expect(mockRemove).toHaveBeenCalledWith([VALID_PATH]);

        expect(result).toEqual({
            path: VALID_PATH,
            deleted: true,
        });
    });

    test("rejects deletion of another user's file", async () => {
        const { deleteFile } = loadService();

        const anotherUsersPath =
            `medical-records/another-user/${VALID_UUID}`;

        await expect(
            deleteFile(VALID_UID, anotherUsersPath)
        ).rejects.toThrow("Unauthorized file access.");

        expect(mockRemove).not.toHaveBeenCalled();
        expect(mockCreateClient).not.toHaveBeenCalled();
    });

    test("rejects deletion when Supabase returns no deleted files", async () => {
        mockRemove.mockResolvedValue({
            data: [],
            error: null,
        });

        const { deleteFile } = loadService();

        await expect(
            deleteFile(VALID_UID, VALID_PATH)
        ).rejects.toThrow(
            "File not found or could not be deleted."
        );
    });
});