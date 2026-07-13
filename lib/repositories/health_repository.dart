import '../core/network/api_client.dart';
import '../models/prescription.dart';

class HealthRepository {
  final ApiClient _apiClient;

  HealthRepository(this._apiClient);

  Future<void> prescriptionRegister(List<Map<String, dynamic>> prescriptionData, String consultationId) async {
    await _apiClient.post('/api/health/prescription/$consultationId/add', data: prescriptionData);
  }

  Future<List<Prescription>> getPrescriptions(String patientId) async {
    final response = await _apiClient.get('/api/health/prescription/$patientId');
    final list = response.data as List<dynamic>? ?? [];
    return list.map((json) => Prescription.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<void> addAdherance(Map<String, dynamic> adherence) async {
    await _apiClient.post('/api/health/med-adherence', data: adherence);
  }
}
