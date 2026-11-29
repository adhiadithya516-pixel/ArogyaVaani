import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiService {
  ApiService._();

  static final ApiService instance = ApiService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Map<String, String>> authHeaders() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not authenticated.');
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unable to retrieve Firebase ID token.');
    }

    return {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    };
  }

  Future<Map<String, dynamic>> get(String endpoint) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: await authHeaders(),
    );

    return handleExternalResponse(response);
  }

  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    final headers = await authHeaders();
    headers['Content-Type'] = 'application/json';

    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: headers,
      body: jsonEncode(body ?? {}),
    );

    return handleExternalResponse(response);
  }

  Future<Map<String, dynamic>> delete(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    final headers = await authHeaders();
    headers['Content-Type'] = 'application/json';

    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: headers,
      body: jsonEncode(body ?? {}),
    );

    return handleExternalResponse(response);
  }
  Future<Map<String, dynamic>> publicPost(
  String endpoint, {
  required Map<String, dynamic> body,
}) async {
  final response = await http.post(
    Uri.parse('${ApiConfig.baseUrl}$endpoint'),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
    body: jsonEncode(body),
  );

  return handleExternalResponse(response);
}

  Map<String, dynamic> handleExternalResponse(http.Response response) {
    final dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Invalid response received from server.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected server response.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded['error'];

      final message = error is Map
          ? error['message']?.toString()
          : null;

      throw Exception(
        message ?? 'Request failed with status ${response.statusCode}.',
      );
    }

    return decoded;
  }
}