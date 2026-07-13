import '../core/network/api_client.dart';
import '../models/vitals.dart';

class VitalsRepository {
  final ApiClient _apiClient;

  VitalsRepository(this._apiClient);

  Future<void> registerVital(Map<String, dynamic> data) async {
    await _apiClient.post('/api/lab-result/add-vitals', data: data);
  }

  Future<VitalsData> getVitals() async {
    final response = await _apiClient.get('/api/lab-result/get-vitals/latest');
    return VitalsData.fromJson(response.data as Map<String, dynamic>);
  }

  Future<VitalsData> getVitalById(String vitalId) async {
    final response = await _apiClient.get('/api/lab-result/$vitalId/getVital');
    return VitalsData.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> editVital(Map<String, dynamic> data, String vitalId) async {
    await _apiClient.put('/api/lab-result/$vitalId/vitals', data: data);
  }

  Future<VitalsData> showVitals(String patientId) async {
    final response = await _apiClient.get('/api/$patientId/get-vitals');
    return VitalsData.fromJson(response.data as Map<String, dynamic>);
  }
}
