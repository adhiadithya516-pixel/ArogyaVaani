import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/medicine_result.dart';

class ApiException implements Exception {
  final String message;
  final String code;
  const ApiException(this.message, {this.code = 'unknown'});
  @override
  String toString() => message;
}

class ApiService {
  ApiService({
    http.Client? client,
    Future<String?> Function()? tokenProvider,
    String? baseUrl,
  }) : _client = client ?? http.Client(),
       _tokenProvider = tokenProvider ?? _firebaseToken,
       baseUrl = (baseUrl ??
               const String.fromEnvironment(
                 'API_BASE_URL',
                 defaultValue: 'http://10.0.2.2:5000',
               ))
           .replaceFirst(RegExp(r'/$'), '');

  final http.Client _client;
  final Future<String?> Function() _tokenProvider;
  final String baseUrl;

  static Future<String?> _firebaseToken() async =>
      FirebaseAuth.instance.currentUser?.getIdToken();

  Future<Map<String, dynamic>> identifyMedicine(
    List<int> bytes,
    String filename,
  ) async {
    final extension = filename.split('.').last.toLowerCase();
    final subtype = switch (extension) {
      'png' => 'png',
      'jpg' || 'jpeg' => 'jpeg',
      _ => null,
    };
    if (subtype == null) {
      throw const ApiException(
        'Choose a JPEG or PNG image.',
        code: 'image_read_failed',
      );
    }
    final token = await _tokenProvider();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Please sign in to identify medicine.',
        code: 'auth',
      );
    }
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse('$baseUrl/api/medicine/identify'),
          )
          ..headers['Authorization'] = 'Bearer $token'
          ..files.add(
            http.MultipartFile.fromBytes(
              'file',
              bytes,
              filename: filename,
              contentType: MediaType('image', subtype),
            ),
          );
    try {
      final streamed = await _client
          .send(request)
          .timeout(const Duration(seconds: 55));
      final response = await http.Response.fromStream(
        streamed,
      ).timeout(const Duration(seconds: 10));
      final decoded = _decode(response);
      final data = decoded['data'];
      if (decoded['success'] != true || data is! Map<String, dynamic>) {
        throw const ApiException(
          'The medicine service returned an invalid response.',
          code: 'invalid_response',
        );
      }
      return data;
    } on TimeoutException {
      throw const ApiException(
        'The request timed out. Please try again.',
        code: 'timeout',
      );
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the medicine service. Please try again.',
        code: 'connection',
      );
    }
  }

  Future<List<MedicineHistoryRecord>> getMedicineHistory() async {
    final token = await _tokenProvider();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Please sign in to view medicine history.',
        code: 'auth',
      );
    }
    try {
      final response = await _client
          .get(
            Uri.parse('$baseUrl/api/medicine/history'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
      final decoded = _decode(response);
      final data = decoded['data'];
      if (data is! List) {
        throw const ApiException(
          'The medicine service returned an invalid response.',
          code: 'invalid_response',
        );
      }
      return data
          .map((record) {
            if (record is! Map<String, dynamic>) {
              throw const FormatException('Invalid medicine history record.');
            }
            return MedicineHistoryRecord.fromJson(record);
          })
          .toList(growable: false);
    } on TimeoutException {
      throw const ApiException(
        'The request timed out. Please try again.',
        code: 'timeout',
      );
    } on http.ClientException {
      throw const ApiException(
        'Could not connect to the medicine service. Please try again.',
        code: 'connection',
      );
    } on FormatException {
      throw const ApiException(
        'The medicine service returned an invalid response.',
        code: 'invalid_response',
      );
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const ApiException(
        'The medicine service returned an invalid response.',
        code: 'invalid_response',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        'The medicine service returned an invalid response.',
        code: 'invalid_response',
      );
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      final error = decoded['error'];
      final message = error is Map ? error['message'] : null;
      final errorCode = error is Map ? error['code'] : null;
      throw ApiException(
        message is String && message.isNotEmpty
            ? message
            : 'Medicine identification failed. Please try again.',
        code: errorCode is String ? errorCode : 'service',
      );
    }
    return decoded;
  }
}
