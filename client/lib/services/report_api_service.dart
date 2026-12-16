import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/medical_report.dart';
import 'api_service.dart';

class ReportApiService {
  final ApiService _sharedApi;
  final FirebaseAuth _auth;

  ReportApiService({ApiService? sharedApi, FirebaseAuth? auth})
      : _sharedApi = sharedApi ?? ApiService(),
        _auth = auth ?? FirebaseAuth.instance;

  static const Duration _requestTimeout = Duration(seconds: 45);

  /// Reuses Member 1's shared [ApiService.baseUrl] (`http://10.0.2.2:5000/api`).
  String get apiBaseUrl => ApiService.baseUrl;

  Future<String> _requireAuthToken() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User is not authenticated. Please log in first.');
    }

    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw Exception('Unable to retrieve Firebase ID token.');
    }

    return token;
  }

  /// Uploads a JPEG, PNG, or PDF report using multipart field `file`.
  Future<MedicalReport> uploadReport({
    required Uint8List fileBytes,
    required String fileName,
    required String mimeType,
  }) async {
    final token = await _requireAuthToken();
    final uri = Uri.parse('$apiBaseUrl/reports/upload');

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
      final decoded = _decodeResponse(response);

      if (response.statusCode != 201 || decoded['success'] != true) {
        throw Exception(
          _extractErrorMessage(decoded, 'Failed to analyze medical report.'),
        );
      }

      final reportJson = decoded['report'];
      if (reportJson is! Map) {
        throw Exception('Malformed report payload received from server.');
      }

      return MedicalReport.fromJson(Map<String, dynamic>.from(reportJson));
    } on TimeoutException {
      throw Exception('Upload timed out. Please check your connection and retry.');
    }
  }

  /// Fetches saved reports for the authenticated user via shared [ApiService.get].
  Future<List<MedicalReport>> fetchUserReports() async {
    if (_auth.currentUser == null) {
      return [];
    }

    try {
      final decoded = await _sharedApi.get('/reports').timeout(_requestTimeout);
      final list = decoded['reports'];
      if (list is! List) return [];

      return list
          .whereType()
          .map((e) => MedicalReport.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on TimeoutException {
      throw Exception('Timed out while loading saved reports.');
    }
  }

  /// Fetches a single report with a fresh 60-second signed URL via shared [ApiService.get].
  Future<MedicalReport> fetchReportWithFreshSignedUrl(String reportId) async {
    try {
      final decoded = await _sharedApi
          .get('/reports/$reportId')
          .timeout(_requestTimeout);

      final reportJson = decoded['report'];
      if (reportJson is! Map) {
        throw Exception('Malformed report detail payload received.');
      }

      return MedicalReport.fromJson(Map<String, dynamic>.from(reportJson));
    } on TimeoutException {
      throw Exception('Timed out while refreshing secure document link.');
    }
  }

  /// Deletes a report from Supabase Storage and Firestore.
  Future<void> deleteReport(String reportId) async {
    final token = await _requireAuthToken();
    final uri = Uri.parse('$apiBaseUrl/reports/$reportId');

    try {
      final response = await http.delete(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(_requestTimeout);

      final decoded = _decodeResponse(response);
      if (response.statusCode != 200 || decoded['success'] != true) {
        throw Exception(
          _extractErrorMessage(decoded, 'Failed to delete medical report.'),
        );
      }
    } on TimeoutException {
      throw Exception('Timed out while deleting report.');
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      throw const FormatException('Unexpected JSON structure');
    } catch (_) {
      throw Exception('Received an invalid response from the server.');
    }
  }

  String _extractErrorMessage(Map<String, dynamic> decoded, String fallback) {
    final error = decoded['error'];
    if (error is Map && error['message'] is String) {
      return error['message'] as String;
    }
    return fallback;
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