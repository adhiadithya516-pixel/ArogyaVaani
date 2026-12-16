jest.mock("@google/genai", () => ({
    GoogleGenAI: jest.fn(),
}));

const { GoogleGenAI } = require("@google/genai");

let mockGenerateContent = jest.fn();

process.env.GEMINI_API_KEY = "test-api-key";
process.env.GEMINI_MODEL = "test-gemini-model";

GoogleGenAI.mockImplementation(() => ({
    models: {
        generateContent: mockGenerateContent,
    },
}));

const {
    geminiVisionModel,
    GEMINI_MODEL,
} = require("../src/services/geminiService");

describe("Gemini Service", () => {

    beforeEach(() => {
        mockGenerateContent.mockReset();
        jest.clearAllMocks();

        jest.spyOn(console, "warn").mockImplementation(() => {});
    });

    afterEach(() => {
        jest.useRealTimers();
        jest.restoreAllMocks();
    });

    test("should use the configured Gemini model", async () => {
        const response = { text: "Test successful" };

        mockGenerateContent.mockResolvedValue(response);

        const result = await geminiVisionModel.generateContent({
            contents: "Hello Gemini",
        });

        expect(result).toBe(response);

        expect(mockGenerateContent).toHaveBeenCalledWith({
            contents: "Hello Gemini",
            model: "test-gemini-model",
        });

        expect(GEMINI_MODEL).toBe("test-gemini-model");
    });

    test("should retry when Gemini returns 503", async () => {
        jest.useFakeTimers();

        const response = { text: "Recovered successfully" };

        const serviceError = Object.assign(
            new Error("Service unavailable"),
            { status: 503 }
        );

        mockGenerateContent
            .mockRejectedValueOnce(serviceError)
            .mockResolvedValueOnce(response);

        const promise = geminiVisionModel.generateContent({
            contents: "Test retry",
        });

        await jest.advanceTimersByTimeAsync(1000);

        await expect(promise).resolves.toBe(response);

        expect(mockGenerateContent).toHaveBeenCalledTimes(2);
    });

    test("should retry when Gemini returns 429", async () => {
        jest.useFakeTimers();

        const response = { text: "Request successful" };

        const serviceError = Object.assign(
            new Error("Rate limit exceeded"),
            { status: 429 }
        );

        mockGenerateContent
            .mockRejectedValueOnce(serviceError)
            .mockResolvedValueOnce(response);

        const promise = geminiVisionModel.generateContent({
            contents: "Test rate limit",
        });

        await jest.advanceTimersByTimeAsync(1000);

        await expect(promise).resolves.toBe(response);

        expect(mockGenerateContent).toHaveBeenCalledTimes(2);
    });

    test("should not retry permanent errors", async () => {
        const serviceError = Object.assign(
            new Error("Invalid API key"),
            { status: 403 }
        );

        mockGenerateContent.mockRejectedValue(serviceError);

        await expect(
            geminiVisionModel.generateContent({
                contents: "Test permanent error",
            })
        ).rejects.toThrow("Invalid API key");

        expect(mockGenerateContent).toHaveBeenCalledTimes(1);
    });

        test("should reject requests without contents", async () => {
        await expect(
            geminiVisionModel.generateContent({})
        ).rejects.toThrow(
            "Gemini request must contain contents."
        );

        expect(mockGenerateContent).not.toHaveBeenCalled();
    });

    test("should stop after three failed attempts", async () => {
        jest.useFakeTimers();

        const serviceError = Object.assign(
            new Error("Service unavailable"),
            { status: 503 }
        );

        mockGenerateContent.mockRejectedValue(serviceError);

        const promise = geminiVisionModel.generateContent({
            contents: "Test maximum retries",
        });

        const assertion = expect(promise).rejects.toThrow(
            "Service unavailable"
        );

        await jest.runAllTimersAsync();

        await assertion;

        expect(mockGenerateContent).toHaveBeenCalledTimes(3);
    });

    test("does not make an attempt when the signal is already aborted", async () => {
        const controller = new AbortController();
        controller.abort(new Error("request cancelled"));

        await expect(geminiVisionModel.generateContent({
            contents: "cancelled",
            config: { abortSignal: controller.signal },
        })).rejects.toThrow("request cancelled");
        expect(mockGenerateContent).not.toHaveBeenCalled();
    });

    test("cancels a retry delay and never starts another attempt", async () => {
        jest.useFakeTimers();
        const controller = new AbortController();
        const temporaryError = Object.assign(new Error("busy"), { status: 503 });
        mockGenerateContent.mockRejectedValue(temporaryError);

        const promise = geminiVisionModel.generateContent({
            contents: "cancel during backoff",
            config: { abortSignal: controller.signal },
        });
        // Let the first rejected attempt enter its retry wait.
        await Promise.resolve();
        await Promise.resolve();
        controller.abort(new Error("request cancelled"));

        await expect(promise).rejects.toThrow("request cancelled");
        expect(mockGenerateContent).toHaveBeenCalledTimes(1);
        expect(jest.getTimerCount()).toBe(0);
    });

    test("removes its abort listener after a retry delay completes", async () => {
        jest.useFakeTimers();
        const controller = new AbortController();
        const addListener = jest.spyOn(controller.signal, "addEventListener");
        const removeListener = jest.spyOn(controller.signal, "removeEventListener");
        mockGenerateContent
            .mockRejectedValueOnce(Object.assign(new Error("busy"), { status: 503 }))
            .mockResolvedValueOnce({ text: "ok" });

        const promise = geminiVisionModel.generateContent({
            contents: "retry",
            config: { abortSignal: controller.signal },
        });
        await jest.advanceTimersByTimeAsync(1000);
        await expect(promise).resolves.toEqual({ text: "ok" });

        expect(addListener).toHaveBeenCalledWith("abort", expect.any(Function), { once: true });
        expect(removeListener).toHaveBeenCalledWith("abort", expect.any(Function));
        expect(jest.getTimerCount()).toBe(0);
    });

    test("does not retry an SDK cancellation error", async () => {
        const abortError = Object.assign(new Error("aborted"), { name: "AbortError", status: 503 });
        mockGenerateContent.mockRejectedValue(abortError);

        await expect(geminiVisionModel.generateContent({ contents: "cancelled" }))
            .rejects.toBe(abortError);
        expect(mockGenerateContent).toHaveBeenCalledTimes(1);
    });
});
