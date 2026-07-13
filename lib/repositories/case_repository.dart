import '../core/network/api_client.dart';

class CaseRepository {
  final ApiClient _apiClient;

  CaseRepository(this._apiClient);

  Future<List<dynamic>> getCaseList() async {
    final response = await _apiClient.get('/api/consultation/caserooms');
    return response.data as List<dynamic>? ?? [];
  }
}
