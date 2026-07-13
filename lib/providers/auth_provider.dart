import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:convert';
import 'providers.dart';
import '../models/user.dart';

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? errorMessage;
  final UserDetails? user;

  AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.errorMessage,
    this.user,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    String? errorMessage,
    UserDetails? user,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      user: user ?? this.user,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;

  AuthNotifier(this._ref) : super(AuthState()) {
    tryAutoLogin();
  }

  Future<void> tryAutoLogin() async {
    state = state.copyWith(isLoading: true);
    final secureStorage = _ref.read(secureStorageProvider);
    final token = await secureStorage.getToken();

    if (token != null && token.isNotEmpty) {
      try {
        final user = await _ref.read(authRepositoryProvider).getMe();
        state = AuthState(isAuthenticated: true, user: user);
      } catch (e) {
        await secureStorage.clearAll();
        state = AuthState(isAuthenticated: false);
      }
    } else {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final response = await _ref.read(authRepositoryProvider).login(email, password);
      await _ref.read(secureStorageProvider).saveToken(response.token);
      final user = await _ref.read(authRepositoryProvider).getMe();
      state = AuthState(isAuthenticated: true, user: user);
      return true;
    } catch (e) {
      String msg = 'Login failed';
      if (e is DioException) {
        msg = e.response?.data?['message']?.toString() ?? e.message ?? msg;
      }
      state = state.copyWith(isLoading: false, errorMessage: msg);
      return false;
    }
  }

  Future<bool> register(String firstName, String lastName, String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final response = await _ref.read(authRepositoryProvider).registerUser({
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
      });
      await _ref.read(secureStorageProvider).saveToken(response.token);
      final user = await _ref.read(authRepositoryProvider).getMe();
      state = AuthState(isAuthenticated: true, user: user);
      return true;
    } catch (e) {
      String msg = 'Registration failed';
      if (e is DioException) {
        msg = e.response?.data?['message']?.toString() ?? e.message ?? msg;
      }
      state = state.copyWith(isLoading: false, errorMessage: msg);
      return false;
    }
  }

  Future<void> updateProfile({
    required String id,
    required String fullName,
    required String phone,
    required String language,
    String? filePath,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final profileData = {
        'id': id,
        'fullName': fullName,
        'phone': phone,
        'language': language,
      };

      final formData = FormData();
      formData.files.add(
        MapEntry(
          'data',
          MultipartFile.fromString(
            jsonEncode(profileData),
            contentType: DioMediaType('application', 'json'),
          ),
        ),
      );

      if (filePath != null && filePath.isNotEmpty) {
        final fileName = filePath.split('/').last;
        formData.files.add(
          MapEntry(
            'profilePhoto',
            await MultipartFile.fromFile(filePath, filename: fileName),
          ),
        );
      }

      await _ref.read(authRepositoryProvider).updateProfile(formData);
      final updatedUser = await _ref.read(authRepositoryProvider).getMe();
      state = state.copyWith(isLoading: false, user: updatedUser);
    } catch (e) {
      String msg = 'Failed to update profile';
      if (e is DioException) {
        msg = e.response?.data?['message']?.toString() ?? e.message ?? msg;
      }
      state = state.copyWith(isLoading: false, errorMessage: msg);
    }
  }

  Future<void> logout() async {
    await _ref.read(secureStorageProvider).clearAll();
    state = AuthState(isAuthenticated: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});
