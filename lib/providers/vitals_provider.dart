import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';
import '../models/vitals.dart';

class VitalsState {
  final bool isLoading;
  final String? errorMessage;
  final VitalsData? latestVitals;
  final VitalsData? selectedVital;

  VitalsState({
    this.isLoading = false,
    this.errorMessage,
    this.latestVitals,
    this.selectedVital,
  });

  VitalsState copyWith({
    bool? isLoading,
    String? errorMessage,
    VitalsData? latestVitals,
    VitalsData? selectedVital,
  }) {
    return VitalsState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      latestVitals: latestVitals ?? this.latestVitals,
      selectedVital: selectedVital ?? this.selectedVital,
    );
  }
}

class VitalsNotifier extends StateNotifier<VitalsState> {
  final Ref _ref;

  VitalsNotifier(this._ref) : super(VitalsState());

  Future<void> fetchLatestVitals() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final data = await _ref.read(vitalsRepositoryProvider).getVitals();
      state = state.copyWith(isLoading: false, latestVitals: data);
    } catch (e) {
      // If 404 / no vitals found, we set latestVitals to null and clear error (matching Angular show-vitals empty state)
      state = state.copyWith(isLoading: false, latestVitals: null);
    }
  }

  Future<void> getVitalById(String id) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final data = await _ref.read(vitalsRepositoryProvider).getVitalById(id);
      state = state.copyWith(isLoading: false, selectedVital: data);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> registerVital(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref.read(vitalsRepositoryProvider).registerVital(data);
      await fetchLatestVitals();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> editVital(Map<String, dynamic> data, String vitalId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref.read(vitalsRepositoryProvider).editVital(data, vitalId);
      await fetchLatestVitals();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final vitalsProvider = StateNotifierProvider<VitalsNotifier, VitalsState>((ref) {
  return VitalsNotifier(ref);
});
