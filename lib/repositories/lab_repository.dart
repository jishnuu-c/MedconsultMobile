import '../core/network/api_client.dart';
import '../models/lab_result.dart';

class LabRepository {
  final ApiClient _apiClient;

  LabRepository(this._apiClient);

  Future<void> registerLabResult(Map<String, dynamic> data) async {
    await _apiClient.post('/api/lab-result/add', data: data);
  }

  Future<List<LabResult>> getLabResults(String patientId) async {
    final response = await _apiClient.get('/api/lab-result/patient/$patientId');
    final list = response.data as List<dynamic>? ?? [];
    return list.map((json) => LabResult.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<LabResult> getLabResultById(String labResultId) async {
    final response = await _apiClient.get('/api/lab-result/view/$labResultId');
    return LabResult.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> updateLabResult(Map<String, dynamic> data, String labResultId) async {
    await _apiClient.put('/api/lab-result/$labResultId/review', data: data);
  }
}
