import 'package:flutter_riverpod/flutter_riverpod.dart';

// Services
import '../core/services/secure_storage_service.dart';
import '../core/network/api_client.dart';
import '../core/network/websocket_service.dart';

// Repositories
import '../repositories/auth_repository.dart';
import '../repositories/patient_repository.dart';
import '../repositories/doctor_repository.dart';
import '../repositories/vitals_repository.dart';
import '../repositories/lab_repository.dart';
import '../repositories/health_repository.dart';
import '../repositories/appointment_repository.dart';
import '../repositories/case_repository.dart';

// Expose Secure Storage
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

// Expose API Client
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return ApiClient(storage);
});

// Expose WebSocket Service
final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  final client = ref.watch(apiClientProvider);
  return WebSocketService(client);
});

// Expose Repositories
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return AuthRepository(client);
});

final patientRepositoryProvider = Provider<PatientRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return PatientRepository(client);
});

final doctorRepositoryProvider = Provider<DoctorRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return DoctorRepository(client);
});

final vitalsRepositoryProvider = Provider<VitalsRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return VitalsRepository(client);
});

final labRepositoryProvider = Provider<LabRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return LabRepository(client);
});

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return HealthRepository(client);
});

final appointmentRepositoryProvider = Provider<AppointmentRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return AppointmentRepository(client);
});

final caseRepositoryProvider = Provider<CaseRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return CaseRepository(client);
});
