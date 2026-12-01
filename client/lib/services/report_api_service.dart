import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/medical_report.dart';

class ReportApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5000',
  );

  Future<String?> _getAuthToken() async {
    try {
      return await FirebaseAuth.instance.currentUser?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  /// Uploads an image to POST /api/reports/upload and parses the bilingual response.
  Future<MedicalReport> uploadReport({
    required Uint8List imageBytes,
    required String fileName,
    required String mimeType,
  }) async {
    final token = await _getAuthToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please log in before uploading a medical report.');
    }

    final uri = Uri.parse('$baseUrl/api/reports/upload');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: fileName,
          contentType: MediaType.parse(mimeType),
        ),
      );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 201 || decoded['success'] != true) {
      final message = decoded['error']?['message']?.toString() ??
          'Failed to analyze medical report.';
      throw Exception(message);
    }

    return MedicalReport.fromJson(decoded['report'] as Map<String, dynamic>);
  }

  /// Offline demo report so Member 4 UI can be tested before live backend keys arrive.
  MedicalReport getSampleDemoReport() {
    return MedicalReport(
      id: 'demo-report-001',
      reportTitle: 'Complete Blood Count & Fasting Sugar',
      fileName: 'sample_lab_report.jpg',
      ocrConfidence: 92,
      createdAt: DateTime.now().toIso8601String(),
      english: LocalizedReportContent(
        summary:
            'Your blood hemoglobin is healthy, while your fasting blood sugar is slightly higher than the normal morning range.',
        keyFindings: [
          ReportFinding(
            parameter: 'Hemoglobin',
            value: '13.4 g/dL',
            status: 'Normal',
            explanation: 'Your oxygen-carrying red blood cells are at a good level.',
          ),
          ReportFinding(
            parameter: 'Fasting Blood Glucose',
            value: '118 mg/dL',
            status: 'High',
            explanation: 'Slightly above the usual 70–100 mg/dL morning target.',
          ),
        ],
        nextSteps: [
          'Avoid sugary tea, sweets, and white rice before your next checkup.',
          'Take a gentle 20-minute walk after meals if comfortable.',
          'Show this report to your doctor during your next visit.',
        ],
        disclaimer:
            'This simplified summary is for understanding only and is not a medical diagnosis. Please consult your doctor.',
      ),
      kannada: LocalizedReportContent(
        summary:
            'ನಿಮ್ಮ ರಕ್ತದಲ್ಲಿನ ಹಿಮೋಗ್ಲೋಬಿನ್ ಪ್ರಮಾಣ ಆರೋಗ್ಯಕರವಾಗಿದೆ, ಆದರೆ ಬೆಳಗಿನ ಉಪವಾಸದ ಸಕ್ಕರೆ ಪ್ರಮಾಣ ಸ್ವಲ್ಪ ಹೆಚ್ಚಾಗಿದೆ.',
        keyFindings: [
          ReportFinding(
            parameter: 'ಹಿಮೋಗ್ಲೋಬಿನ್ (Hemoglobin)',
            value: '13.4 g/dL',
            status: 'Normal',
            explanation: 'ನಿಮ್ಮ ರಕ್ತದ ಮಟ್ಟ ಉತ್ತಮವಾಗಿದೆ.',
          ),
          ReportFinding(
            parameter: 'ಉಪವಾಸದ ರಕ್ತದ ಸಕ್ಕರೆ (Fasting Glucose)',
            value: '118 mg/dL',
            status: 'High',
            explanation: 'ಬೆಳಗಿನ ಸಾಮಾನ್ಯ ಮಟ್ಟಕ್ಕಿಂತ (70–100 mg/dL) ಸ್ವಲ್ಪ ಹೆಚ್ಚಾಗಿದೆ.',
          ),
        ],
        nextSteps: [
          'ಸಿಹಿ ಪದಾರ್ಥಗಳು ಮತ್ತು ಸಕ್ಕರೆ ಚಹಾವನ್ನು ಕಡಿಮೆ ಮಾಡಿ.',
          'ಊಟದ ನಂತರ 20 ನಿಮಿಷ ನಿಧಾನವಾಗಿ ನಡೆಯಿರಿ.',
          'ಮುಂದಿನ ಭೇಟಿಯಲ್ಲಿ ಈ ವರದಿಯನ್ನು ನಿಮ್ಮ ವೈದ್ಯರಿಗೆ ತೋರಿಸಿ.',
        ],
        disclaimer:
            'ಈ ಸರಳೀಕೃತ ಮಾಹಿತಿಯು ತಿಳುವಳಿಕೆಗಾಗಿ ಮಾತ್ರ, ಇದು ವೈದ್ಯಕೀಯ ರೋಗನಿರ್ಣಯವಲ್ಲ. ದಯವಿಟ್ಟು ನಿಮ್ಮ ವೈದ್ಯರನ್ನು ಸಂಪರ್ಕಿಸಿ.',
      ),
    );
  }
}
