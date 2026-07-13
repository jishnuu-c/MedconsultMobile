import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';
import '../models/patient.dart';
import '../core/untils/dio_error_utils.dart';

class PatientState {
  final bool isLoading;
  final String? errorMessage;
  final List<Patient> patients;
  final Patient? currentPatient;
  final Patient? selectedPatient;

  PatientState({
    this.isLoading = false,
    this.errorMessage,
    this.patients = const [],
    this.currentPatient,
    this.selectedPatient,
  });

  PatientState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<Patient>? patients,
    Patient? currentPatient,
    Patient? selectedPatient,
  }) {
    return PatientState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      patients: patients ?? this.patients,
      currentPatient: currentPatient ?? this.currentPatient,
      selectedPatient: selectedPatient ?? this.selectedPatient,
    );
  }
}

class PatientNotifier extends StateNotifier<PatientState> {
  final Ref _ref;

  PatientNotifier(this._ref) : super(PatientState());

  Future<bool> registerPatient(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref.read(patientRepositoryProvider).registerPatient(data);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> fetchPatients() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref.read(patientRepositoryProvider).getPatients();
      state = state.copyWith(isLoading: false, patients: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> fetchPatientsByDoctor() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref
          .read(patientRepositoryProvider)
          .getPatientByDoctorId();
      state = state.copyWith(isLoading: false, patients: list);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: extractErrorMessage(e),
      );
    }
  }

  Future<void> getPatientById(String id) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final patient = await _ref
          .read(patientRepositoryProvider)
          .getPatientById(id);
      state = state.copyWith(isLoading: false, selectedPatient: patient);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> loadCurrentPatientDetails() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final patient = await _ref
          .read(patientRepositoryProvider)
          .patientDetails();
      state = state.copyWith(isLoading: false, currentPatient: patient);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
}

final patientProvider = StateNotifierProvider<PatientNotifier, PatientState>((
  ref,
) {
  return PatientNotifier(ref);
});
