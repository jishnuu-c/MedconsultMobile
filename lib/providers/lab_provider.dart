import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';
import '../models/lab_result.dart';
import '../core/untils/dio_error_utils.dart';

class LabState {
  final bool isLoading;
  final String? errorMessage;
  final List<LabResult> labResults;
  final LabResult? selectedLabResult;

  LabState({
    this.isLoading = false,
    this.errorMessage,
    this.labResults = const [],
    this.selectedLabResult,
  });

  LabState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<LabResult>? labResults,
    LabResult? selectedLabResult,
  }) {
    return LabState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      labResults: labResults ?? this.labResults,
      selectedLabResult: selectedLabResult ?? this.selectedLabResult,
    );
  }
}

class LabNotifier extends StateNotifier<LabState> {
  final Ref _ref;

  LabNotifier(this._ref) : super(LabState());

  Future<void> fetchLabResults(String patientId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref
          .read(labRepositoryProvider)
          .getLabResults(patientId);
      state = state.copyWith(isLoading: false, labResults: list);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: extractErrorMessage(e),
      );
    }
  }

  Future<void> fetchLabResultById(String id) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _ref.read(labRepositoryProvider).getLabResultById(id);
      state = state.copyWith(isLoading: false, selectedLabResult: res);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> registerLabResult(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref.read(labRepositoryProvider).registerLabResult(data);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateLabResultReview(
    String labResultId,
    Map<String, dynamic> data,
  ) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref.read(labRepositoryProvider).updateLabResult(data, labResultId);
      if (state.selectedLabResult?.labResultId == labResultId) {
        final updatedResult = state.selectedLabResult!.copyWith(
          labStatus: data['labStatus'] as String?,
          doctorNotes: data['doctorNotes'] as String?,
        );
        state = state.copyWith(selectedLabResult: updatedResult);
      }
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final labProvider = StateNotifierProvider<LabNotifier, LabState>((ref) {
  return LabNotifier(ref);
});
