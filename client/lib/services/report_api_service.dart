import 'dart:async';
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

  static const Duration _requestTimeout = Duration(seconds: 45);

  Future<String?> _getAuthToken() async {
    try {
      return await FirebaseAuth.instance.currentUser?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _decodeJsonObject(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      throw const FormatException('Unexpected JSON root type');
    } catch (_) {
      throw Exception('Received an invalid response from the server.');
    }
  }

  Future<MedicalReport> uploadReport({
    required Uint8List fileBytes,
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
          'file',
          fileBytes,
          filename: fileName,
          contentType: MediaType.parse(mimeType),
        ),
      );

    try {
      final streamedResponse = await request.send().timeout(_requestTimeout);
      final response = await http.Response.fromStream(streamedResponse);
      final decoded = _decodeJsonObject(response.body);

      if (response.statusCode != 201 || decoded['success'] != true) {
        final message = decoded['error']?['message']?.toString() ??
            'Failed to analyze medical report.';
        throw Exception(message);
      }

      final reportJson = decoded['report'];
      if (reportJson is! Map<String, dynamic>) {
        throw Exception('Malformed report payload received from server.');
      }

      return MedicalReport.fromJson(reportJson);
    } on TimeoutException {
      throw Exception('Upload timed out. Please check your connection and retry.');
    }
  }

  Future<List<MedicalReport>> fetchUserReports() async {
    final token = await _getAuthToken();
    if (token == null || token.isEmpty) {
      return [];
    }

    final uri = Uri.parse('$baseUrl/api/reports');
    try {
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(_requestTimeout);

      final decoded = _decodeJsonObject(response.body);
      if (response.statusCode != 200 || decoded['success'] != true) {
        final message = decoded['error']?['message']?.toString() ??
            'Failed to load saved reports.';
        throw Exception(message);
      }

      final list = decoded['reports'];
      if (list is! List) return [];

      return list
          .whereType<Map<String, dynamic>>()
          .map(MedicalReport.fromJson)
          .toList();
    } on TimeoutException {
      throw Exception('Timed out while loading saved reports.');
    }
  }

  Future<MedicalReport> fetchReportWithFreshSignedUrl(String reportId) async {
    final token = await _getAuthToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please log in to view your original report.');
    }

    final uri = Uri.parse('$baseUrl/api/reports/$reportId');
    try {
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(_requestTimeout);

      final decoded = _decodeJsonObject(response.body);
      if (response.statusCode != 200 || decoded['success'] != true) {
        final message = decoded['error']?['message']?.toString() ??
            'Failed to generate secure download link.';
        throw Exception(message);
      }

      final reportJson = decoded['report'];
      if (reportJson is! Map<String, dynamic>) {
        throw Exception('Malformed report detail payload received.');
      }

      return MedicalReport.fromJson(reportJson);
    } on TimeoutException {
      throw Exception('Timed out while refreshing secure document link.');
    }
  }

  Future<void> deleteReport(String reportId) async {
    final token = await _getAuthToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please log in before deleting a report.');
    }

    final uri = Uri.parse('$baseUrl/api/reports/$reportId');
    try {
      final response = await http.delete(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(_requestTimeout);

      final decoded = _decodeJsonObject(response.body);
      if (response.statusCode != 200 || decoded['success'] != true) {
        final message = decoded['error']?['message']?.toString() ??
            'Failed to delete medical report.';
        throw Exception(message);
      }
    } on TimeoutException {
      throw Exception('Timed out while deleting report.');
    }
  }

  MedicalReport getSampleDemoReport() {
    return MedicalReport(
      id: 'demo-report-001',
      reportTitle: 'Complete Blood Count & Fasting Sugar',
      fileName: 'sample_lab_report.jpg',
      mimeType: 'image/jpeg',
      ocrConfidence: 92,
      createdAt: DateTime.now().toIso8601String(),
      isDemo: true,
      english: LocalizedReportContent(
        summary:
            'Your blood hemoglobin is 13.4 g/dL (within normal range), while your fasting blood glucose is 118 mg/dL, slightly above the usual 70–100 mg/dL morning range.',
        keyFindings: [
          ReportFinding(
            parameter: 'Hemoglobin',
            value: '13.4 g/dL',
            status: 'Normal',
            explanation: 'Hemoglobin carries oxygen throughout your body.',
          ),
          ReportFinding(
            parameter: 'Fasting Blood Glucose',
            value: '118 mg/dL',
            status: 'High',
            explanation: 'Slightly above the usual 70–100 mg/dL morning reference range.',
          ),
        ],
        nextSteps: [
          'Share this report with your doctor during your next visit.',
          'Ask your doctor about morning fasting sugar targets.',
        ],
        disclaimer:
            'This simplified summary is for understanding only and is not a medical diagnosis. Please consult a qualified doctor.',
      ),
      kannada: LocalizedReportContent(
        summary:
            'ನಿಮ್ಮ ರಕ್ತದಲ್ಲಿನ ಹಿಮೋಗ್ಲೋಬಿನ್ 13.4 g/dL (ಸಾಮಾನ್ಯ ಮಟ್ಟ) ಇದ್ದು, ಬೆಳಗಿನ ಉಪವಾಸದ ಸಕ್ಕರೆ ಪ್ರಮಾಣ 118 mg/dL (70–100 mg/dL ಸಾಮಾನ್ಯ ಮಟ್ಟಕ್ಕಿಂತ ಸ್ವಲ್ಪ ಹೆಚ್ಚು) ಇದೆ.',
        keyFindings: [
          ReportFinding(
            parameter: 'ಹಿಮೋಗ್ಲೋಬಿನ್ (Hemoglobin)',
            value: '13.4 g/dL',
            status: 'Normal',
            explanation: 'ಹಿಮೋಗ್ಲೋಬಿನ್ ದೇಹಕ್ಕೆ ಆಮ್ಲಜನಕವನ್ನು ಸಾಗಿಸುತ್ತದೆ.',
          ),
          ReportFinding(
            parameter: 'ಉಪವಾಸದ ರಕ್ತದ ಸಕ್ಕರೆ (Fasting Glucose)',
            value: '118 mg/dL',
            status: 'High',
            explanation: 'ಬೆಳಗಿನ ಸಾಮಾನ್ಯ ಮಟ್ಟಕ್ಕಿಂತ (70–100 mg/dL) ಸ್ವಲ್ಪ ಹೆಚ್ಚಾಗಿದೆ.',
          ),
        ],
        nextSteps: [
          'ಮುಂದಿನ ಭೇಟಿಯಲ್ಲಿ ಈ ವರದಿಯನ್ನು ನಿಮ್ಮ ವೈದ್ಯರಿಗೆ ತೋರಿಸಿ.',
          'ಉಪವಾಸದ ಸಕ್ಕರೆ ಮಟ್ಟದ ಬಗ್ಗೆ ವೈದ್ಯರ ಸಲಹೆ ಪಡೆಯಿರಿ.',
        ],
        disclaimer:
            'ಈ ಸರಳೀಕೃತ ಸಾರಾಂಶವು ಮಾಹಿತಿಗಾಗಿ ಮಾತ್ರ ಮತ್ತು ವೈದ್ಯಕೀಯ ರೋಗನಿರ್ಣಯವಲ್ಲ. ದಯವಿಟ್ಟು ಅರ್ಹ ವೈದ್ಯರನ್ನು ಸಂಪರ್ಕಿಸಿ.',
      ),
    );
  }
}
