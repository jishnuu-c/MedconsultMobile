import '../core/network/api_client.dart';

class AppointmentRepository {
  final ApiClient _apiClient;

  AppointmentRepository(this._apiClient);

  Future<void> bookConsultation(
    String doctorId,
    String patientId,
    Map<String, dynamic> data,
  ) async {
    await _apiClient.post(
      '/api/doctors/$doctorId/book_appointment/$patientId',
      data: data,
    );
  }

  Future<List<dynamic>> showAppointments() async {
    final response = await _apiClient.get('/api/doctors/appointments/all');
    return response.data as List<dynamic>? ?? [];
  }

  Future<List<dynamic>> showTodayAppointments() async {
    final response = await _apiClient.get('/api/doctors/appointments/today');
    // The Angular component has: this.appointments = res.data ?? res ?? [];
    if (response.data is Map && (response.data as Map).containsKey('data')) {
      return (response.data as Map)['data'] as List<dynamic>? ?? [];
    }
    return response.data as List<dynamic>? ?? [];
  }

  Future<Map<String, dynamic>> showAppointmentsById(
    String doctorId,
    String appointmentId,
  ) async {
    final response = await _apiClient.get(
      '/api/doctors/$doctorId/appointments/$appointmentId',
    );
    return response.data as Map<String, dynamic>;
  }

  Future<void> updateAppointment(
    String appointmentId,
    Map<String, dynamic> body,
  ) async {
    await _apiClient.put(
      '/api/doctors/appointments/$appointmentId',
      data: body,
    );
  }

  // Backend returns a single appointment object (the patient's next
  // upcoming appointment), not a list - matches the Angular client:
  // this.patient = res; (patient-dashboard.ts)
  Future<Map<String, dynamic>?> getLatestAppointment() async {
    final response = await _apiClient.get('/api/patients/next-appointment');
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    return null;
  }
}
