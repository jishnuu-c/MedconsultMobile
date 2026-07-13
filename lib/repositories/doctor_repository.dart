import '../core/network/api_client.dart';
import '../models/doctor.dart';

class DoctorRepository {
  final ApiClient _apiClient;

  DoctorRepository(this._apiClient);

  Future<void> registerDoctor(Map<String, dynamic> data) async {
    await _apiClient.post('/api/doctors/register', data: data);
  }

  Future<Doctor> getDoctorById(String id) async {
    final response = await _apiClient.get('/api/doctors/$id');
    return Doctor.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<Doctor>> getDoctors() async {
    final response = await _apiClient.get('/api/doctors/all');
    final list = response.data as List<dynamic>? ?? [];
    return list.map((json) => Doctor.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<List<dynamic>> getScheduleByDoctorId(String doctorId) async {
    final response = await _apiClient.get('/api/doctors/$doctorId/schedules');
    return response.data as List<dynamic>? ?? [];
  }

  Future<void> bookConsultation(String doctorId, Map<String, dynamic> data) async {
    await _apiClient.post('/api/doctors/$doctorId/book_appointment', data: data);
  }

  Future<void> registerSchedule(Map<String, dynamic> data) async {
    await _apiClient.post('/api/doctors/add-schedules', data: data);
  }

  Future<List<dynamic>> schedules() async {
    final response = await _apiClient.get('/api/doctors/my-schedules');
    return response.data as List<dynamic>? ?? [];
  }

  Future<String> deleteSchedule(String scheduleId) async {
    final response = await _apiClient.delete('/api/doctors/schedule/delete/$scheduleId');
    return response.data?.toString() ?? 'Deleted';
  }

  Future<Map<String, dynamic>> getConsultationDetails(String consultationId) async {
    final response = await _apiClient.get('/api/consultation/$consultationId');
    return response.data as Map<String, dynamic>;
  }
}
