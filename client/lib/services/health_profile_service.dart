import '../models/health_profile_model.dart';
import 'api_service.dart';

class HealthProfileService {
  final ApiService _apiService = ApiService();

  // Retrieve authenticated user's health profile.
  Future<HealthProfileModel> getHealthProfile() async {
    final response = await _apiService.get('/records/profile');

    if (response['success'] != true || response['profile'] is! Map) {
      throw Exception('Unable to retrieve health profile.');
    }

    return HealthProfileModel.fromJson(
      Map<String, dynamic>.from(response['profile']),
    );
  }

  // Save or update authenticated user's health profile.
  Future<HealthProfileModel> updateHealthProfile(
    HealthProfileModel profile,
  ) async {
    final response = await _apiService.put(
      '/records/profile',
      profile.toJson(),
    );

    if (response['success'] != true || response['profile'] is! Map) {
      throw Exception('Unable to update health profile.');
    }

    return HealthProfileModel.fromJson(
      Map<String, dynamic>.from(response['profile']),
    );
  }
}
