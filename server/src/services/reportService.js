const { createWorker } = require("tesseract.js");
const pdfParse = require("pdf-parse");
const { geminiVisionModel } = require("./geminiService");

const SUPPORTED_MIME_TYPES = ["image/jpeg", "image/png", "application/pdf"];
const ALLOWED_STATUSES = ["Normal", "High", "Low", "Needs Review"];

function createReportError(message, code, statusCode = 400) {
  const err = new Error(message);
  err.code = code;
  err.statusCode = statusCode;
  return err;
}

async function extractTextFromImage(buffer) {
  if (!Buffer.isBuffer(buffer) || buffer.length === 0) {
    throw createReportError("Report image buffer is empty.", "MISSING_REPORT_FILE", 400);
  }

  const worker = await createWorker("eng");
  try {
    const {
      data: { text, confidence },
    } = await worker.recognize(buffer);

    return {
      rawText: (text || "").trim(),
      confidence: typeof confidence === "number" ? Math.round(confidence) : 0,
    };
  } catch (error) {
    throw createReportError(
      `OCR text extraction failed: ${error.message}`,
      "OCR_EXTRACTION_FAILED",
      502
    );
  } finally {
    await worker.terminate();
  }
}

async function extractTextFromPdf(buffer) {
  if (!Buffer.isBuffer(buffer) || buffer.length === 0) {
    throw createReportError("Report PDF buffer is empty.", "MISSING_REPORT_FILE", 400);
  }

  try {
    const parsed = await pdfParse(buffer);
    const rawText = (parsed?.text || "").trim();
    return {
      rawText,
      confidence: rawText.length > 0 ? 95 : 0,
    };
  } catch (error) {
    throw createReportError(
      `PDF text extraction failed: ${error.message}`,
      "PDF_EXTRACTION_FAILED",
      422
    );
  }
}

async function extractReportText(buffer, mimetype) {
  if (!Buffer.isBuffer(buffer) || buffer.length === 0) {
    throw createReportError("Report file is missing or empty.", "MISSING_REPORT_FILE", 400);
  }

  if (!SUPPORTED_MIME_TYPES.includes(mimetype)) {
    throw createReportError(
      "Unsupported file format. Only PDF, JPEG, and PNG are allowed.",
      "UNSUPPORTED_FILE_TYPE",
      415
    );
  }

  if (mimetype === "application/pdf") {
    return extractTextFromPdf(buffer);
  }

  return extractTextFromImage(buffer);
}

function validateLanguageSection(section, langName) {
  if (!section || typeof section !== "object") {
    throw createReportError(
      `Gemini response missing ${langName} section.`,
      "INVALID_AI_RESPONSE",
      502
    );
  }

  if (typeof section.summary !== "string" || !section.summary.trim()) {
    throw createReportError(
      `Gemini response missing ${langName}.summary.`,
      "INVALID_AI_RESPONSE",
      502
    );
  }

  if (!Array.isArray(section.keyFindings)) {
    throw createReportError(
      `Gemini response missing ${langName}.keyFindings array.`,
      "INVALID_AI_RESPONSE",
      502
    );
  }

  for (const finding of section.keyFindings) {
    if (
      !finding ||
      typeof finding.parameter !== "string" ||
      !finding.parameter.trim() ||
      typeof finding.value !== "string" ||
      !finding.value.trim() ||
      typeof finding.explanation !== "string" ||
      !finding.explanation.trim()
    ) {
      throw createReportError(
        `Gemini response contains malformed keyFinding in ${langName}.`,
        "INVALID_AI_RESPONSE",
        502
      );
    }

    if (!ALLOWED_STATUSES.includes(finding.status)) {
      finding.status = "Needs Review";
    }
  }

  if (!Array.isArray(section.nextSteps) || section.nextSteps.length === 0) {
    throw createReportError(
      `Gemini response missing ${langName}.nextSteps.`,
      "INVALID_AI_RESPONSE",
      502
    );
  }

  if (typeof section.disclaimer !== "string" || !section.disclaimer.trim()) {
    throw createReportError(
      `Gemini response missing ${langName}.disclaimer.`,
      "INVALID_AI_RESPONSE",
      502
    );
  }
}

function validateSimplifiedReport(parsed) {
  if (!parsed || typeof parsed !== "object") {
    throw createReportError("Malformed AI response payload.", "INVALID_AI_RESPONSE", 502);
  }

  if (typeof parsed.reportTitle !== "string" || !parsed.reportTitle.trim()) {
    throw createReportError("Gemini response missing reportTitle.", "INVALID_AI_RESPONSE", 502);
  }

  validateLanguageSection(parsed.english, "english");
  validateLanguageSection(parsed.kannada, "kannada");

  return parsed;
}

async function simplifyMedicalReport({ rawText, buffer, mimetype }) {
  if (!buffer && (!rawText || !rawText.trim())) {
    throw createReportError(
      "No readable content available for report analysis.",
      "EMPTY_REPORT_CONTENT",
      422
    );
  }

  const prompt = `You are ArogyaVani, a careful medical report assistant for elderly patients in India.
Analyze the attached medical report (${mimetype === "application/pdf" ? "PDF document" : "image"}) and the extracted text below.

Strict Medical Accuracy Rules:
1. NEVER invent medical test values, units, or reference ranges.
2. Preserve exact measurements and units exactly as shown in the original report.
3. Use the laboratory's reference ranges shown on the report when available.
4. If any value, unit, or label is unclear, smudged, or unreadable, mark its value or status as "Needs Review".
5. Ensure the English and Kannada summaries and keyFindings preserve identical numerical values and statuses.
6. NEVER diagnose diseases or conditions, NEVER recommend starting/stopping/changing medications or treatments, and avoid falsely reassuring statements.
7. Always advise consulting a qualified doctor for any abnormal, borderline, or unclear findings.

Extracted Report Text:
"""
${rawText || "(No machine-readable text extracted; inspect the attached document directly)"}
"""

Return ONLY valid JSON (no markdown fences) with this exact structure:
{
  "reportTitle": "Short title of the test/report (e.g., Complete Blood Count)",
  "english": {
    "summary": "2-3 clear, objective sentences explaining what this report shows in plain everyday English without diagnosing.",
    "keyFindings": [
      {
        "parameter": "Test or marker name",
        "value": "Exact measured value with unit as printed (or 'Needs Review' if unclear)",
        "status": "Normal | High | Low | Needs Review",
        "explanation": "One simple, non-diagnostic sentence explaining what this parameter measures"
      }
    ],
    "nextSteps": ["Practical questions to ask their doctor and reminder to consult a physician"],
    "disclaimer": "This simplified summary is for understanding only and is not a medical diagnosis. Please consult a qualified doctor."
  },
  "kannada": {
    "summary": "2-3 clear, objective sentences in natural Kannada conveying the exact same findings without diagnosing.",
    "keyFindings": [
      {
        "parameter": "Test name in Kannada (with English term in brackets)",
        "value": "Exact same measured value and unit as English",
        "status": "Normal | High | Low | Needs Review",
        "explanation": "Simple Kannada explanation matching the English meaning"
      }
    ],
    "nextSteps": ["Practical advice in simple Kannada to consult a qualified doctor"],
    "disclaimer": "ಈ ಸರಳೀಕೃತ ಸಾರಾಂಶವು ಮಾಹಿತಿಗಾಗಿ ಮಾತ್ರ ಮತ್ತು ವೈದ್ಯಕೀಯ ರೋಗನಿರ್ಣಯವಲ್ಲ. ದಯವಿಟ್ಟು ಅರ್ಹ ವೈದ್ಯರನ್ನು ಸಂಪರ್ಕಿಸಿ."
  }
}`;

  const contents = [
    {
      role: "user",
      parts: [
        { text: prompt },
        ...(buffer && mimetype && SUPPORTED_MIME_TYPES.includes(mimetype)
          ? [
              {
                inlineData: {
                  mimeType: mimetype,
                  data: buffer.toString("base64"),
                },
              },
            ]
          : []),
      ],
    },
  ];

  let response;
  try {
    response = await geminiVisionModel.generateContent({ contents });
  } catch (error) {
    throw createReportError(
      `Gemini report analysis failed: ${error.message}`,
      "GEMINI_ANALYSIS_FAILED",
      502
    );
  }

  const responseText =
    typeof response?.text === "function"
      ? response.text()
      : response?.text ||
        response?.candidates?.[0]?.content?.parts?.[0]?.text ||
        "";

  const cleanedJson = responseText
    .replace(/^```json\s*/i, "")
    .replace(/^```\s*/i, "")
    .replace(/\s*```$/i, "")
    .trim();

  let parsed;
  try {
    parsed = JSON.parse(cleanedJson);
  } catch {
    throw createReportError(
      "AI returned malformed JSON for medical report summary.",
      "INVALID_AI_JSON",
      502
    );
  }

  return validateSimplifiedReport(parsed);
}

module.exports = {
  SUPPORTED_MIME_TYPES,
  extractTextFromImage,
  extractTextFromPdf,
  extractReportText,
  validateSimplifiedReport,
  simplifyMedicalReport,
};
