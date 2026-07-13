import '../core/network/api_client.dart';
import '../models/patient.dart';

class PatientRepository {
  final ApiClient _apiClient;

  PatientRepository(this._apiClient);

  Future<void> registerPatient(Map<String, dynamic> data) async {
    await _apiClient.post('/api/patients/register', data: data);
  }

  Future<List<Patient>> getPatients() async {
    final response = await _apiClient.get('/api/patients/all');
    final list = response.data as List<dynamic>? ?? [];
    return list.map((json) => Patient.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<Patient> getPatientById(String id) async {
    final response = await _apiClient.get('/api/patients/$id');
    return Patient.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<Patient>> getPatientByDoctorId() async {
    final response = await _apiClient.get('/api/doctors/lab-patient');
    final list = response.data as List<dynamic>? ?? [];
    return list.map((json) => Patient.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<Patient> patientDetails() async {
    final response = await _apiClient.get('/api/patients/me');
    return Patient.fromJson(response.data as Map<String, dynamic>);
  }
}
