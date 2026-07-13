import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';
import '../models/prescription.dart';

class HealthState {
  final bool isLoading;
  final String? errorMessage;
  final List<Prescription> prescriptions;

  HealthState({
    this.isLoading = false,
    this.errorMessage,
    this.prescriptions = const [],
  });

  HealthState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<Prescription>? prescriptions,
  }) {
    return HealthState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      prescriptions: prescriptions ?? this.prescriptions,
    );
  }
}

class HealthNotifier extends StateNotifier<HealthState> {
  final Ref _ref;

  HealthNotifier(this._ref) : super(HealthState());

  Future<void> fetchPrescriptions(String patientId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref.read(healthRepositoryProvider).getPrescriptions(patientId);
      state = state.copyWith(isLoading: false, prescriptions: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> registerPrescription(List<Map<String, dynamic>> prescriptionData, String consultationId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref.read(healthRepositoryProvider).prescriptionRegister(prescriptionData, consultationId);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> logAdherence({
    required String prescriptionId,
    required bool taken,
    String? skippedReason,
    required String patientId,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final adherence = {
        'prescriptionId': prescriptionId,
        'taken': taken,
        'skippedReason': skippedReason,
      };
      await _ref.read(healthRepositoryProvider).addAdherance(adherence);
      // Reload prescriptions to update UI
      await fetchPrescriptions(patientId);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final healthProvider = StateNotifierProvider<HealthNotifier, HealthState>((ref) {
  return HealthNotifier(ref);
});
