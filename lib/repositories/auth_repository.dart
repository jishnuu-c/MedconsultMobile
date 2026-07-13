import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/auth_response.dart';
import '../models/user.dart';

class AuthRepository {
  final ApiClient _apiClient;

  AuthRepository(this._apiClient);

  Future<AuthResponse> registerUser(Map<String, dynamic> data) async {
    final response = await _apiClient.post('/api/auth/register', data: data);
    return AuthResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AuthResponse> login(String email, String password) async {
    final response = await _apiClient.post('/api/auth/login', data: {
      'email': email,
      'password': password,
    });
    return AuthResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<UserDetails> getMe() async {
    final response = await _apiClient.get('/api/auth/me');
    return UserDetails.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> updateProfile(FormData formData) async {
    await _apiClient.dio.put(
      '/api/patients/update-profile',
      data: formData,
      options: Options(
        headers: {
          'Content-Type': 'multipart/form-data',
        },
      ),
    );
  }
}
