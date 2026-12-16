const { GoogleGenAI } = require("@google/genai");

const GEMINI_API_KEY = process.env.GEMINI_API_KEY;
const GEMINI_MODEL = process.env.GEMINI_MODEL || "gemini-3.5-flash-lite";

const MAX_RETRIES = 3;
const INITIAL_RETRY_DELAY = 1000;

if (!GEMINI_API_KEY) {
    throw new Error("GEMINI_API_KEY is missing from environment variables.");
}

const ai = new GoogleGenAI({
    apiKey: GEMINI_API_KEY,
});

// Identify temporary errors that can be retried.
function isRetryableError(error) {
    const status = Number(error.status || error.code);

    return (
        status === 429 ||
        status === 500 ||
        status === 502 ||
        status === 503 ||
        status === 504
    );
}

function cancellationError(signal) {
    return signal.reason || Object.assign(new Error("The operation was aborted."), {
        name: "AbortError",
    });
}

// Wait before retrying, and remove both resources whichever event wins.
function delay(ms, signal) {
    return new Promise((resolve, reject) => {
        if (signal?.aborted) {
            reject(cancellationError(signal));
            return;
        }

        let timer;
        const cleanup = () => {
            if (timer !== undefined) clearTimeout(timer);
            signal?.removeEventListener("abort", onAbort);
        };
        const onAbort = () => {
            cleanup();
            reject(cancellationError(signal));
        };

        signal?.addEventListener("abort", onAbort, { once: true });
        timer = setTimeout(() => {
            cleanup();
            resolve();
        }, ms);
        // Close the race between the initial check and listener registration.
        if (signal?.aborted) onAbort();
    });
}

// Shared Gemini interface.
const geminiVisionModel = {
    generateContent: async (request) => {
        if (!request || !request.contents) {
            throw new Error("Gemini request must contain contents.");
        }
        const signal = request.config?.abortSignal;

        for (let attempt = 1; attempt <= MAX_RETRIES; attempt++) {
            if (signal?.aborted) throw cancellationError(signal);
            try {
                return await ai.models.generateContent({
                    ...request,
                    model: GEMINI_MODEL,
                });

            } catch (error) {
                if (signal?.aborted || error?.name === "AbortError" || error?.code === "ABORT_ERR") {
                    throw error;
                }
                const shouldRetry =
                    isRetryableError(error) && attempt < MAX_RETRIES;

                if (!shouldRetry) {
                    throw error;
                }

                const waitTime =
                    INITIAL_RETRY_DELAY * Math.pow(2, attempt - 1);

                console.warn(
                    `Gemini request failed. Retrying in ${waitTime}ms. Attempt ${attempt}/${MAX_RETRIES}`
                );

                await delay(waitTime, signal);
            }
        }
    },
};

module.exports = {
    ai,
    geminiVisionModel,
    GEMINI_MODEL,
};
