import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';
import '../models/doctor.dart';
import '../core/untils/dio_error_utils.dart';

class DoctorState {
  final bool isLoading;
  final String? errorMessage;
  final List<Doctor> doctors;
  final Doctor? selectedDoctor;
  final List<dynamic> schedules;
  final List<dynamic> filteredSchedules;
  final Map<String, dynamic>? selectedConsultation;

  DoctorState({
    this.isLoading = false,
    this.errorMessage,
    this.doctors = const [],
    this.selectedDoctor,
    this.schedules = const [],
    this.filteredSchedules = const [],
    this.selectedConsultation,
  });

  DoctorState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<Doctor>? doctors,
    Doctor? selectedDoctor,
    List<dynamic>? schedules,
    List<dynamic>? filteredSchedules,
    Map<String, dynamic>? selectedConsultation,
  }) {
    return DoctorState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      doctors: doctors ?? this.doctors,
      selectedDoctor: selectedDoctor ?? this.selectedDoctor,
      schedules: schedules ?? this.schedules,
      filteredSchedules: filteredSchedules ?? this.filteredSchedules,
      selectedConsultation: selectedConsultation ?? this.selectedConsultation,
    );
  }
}

class DoctorNotifier extends StateNotifier<DoctorState> {
  final Ref _ref;

  DoctorNotifier(this._ref) : super(DoctorState());

  Future<bool> registerDoctor(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref.read(doctorRepositoryProvider).registerDoctor(data);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: extractErrorMessage(e),
      );
      return false;
    }
  }

  Future<void> fetchDoctors() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref.read(doctorRepositoryProvider).getDoctors();
      state = state.copyWith(isLoading: false, doctors: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> getDoctorById(String id) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final doc = await _ref.read(doctorRepositoryProvider).getDoctorById(id);
      state = state.copyWith(isLoading: false, selectedDoctor: doc);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> fetchSchedulesForDoctor(String doctorId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref
          .read(doctorRepositoryProvider)
          .getScheduleByDoctorId(doctorId);
      state = state.copyWith(
        isLoading: false,
        schedules: list,
        filteredSchedules: list,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void filterSchedules(DateTime selectedDate) {
    final selectedDay = _getDayOfWeekName(selectedDate.weekday);
    final targetDate = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    final filtered = state.schedules.where((schedule) {
      final from = DateTime.parse(schedule['effectiveFrom'] as String);
      final until = schedule['effectiveUntil'] != null
          ? DateTime.parse(schedule['effectiveUntil'] as String)
          : DateTime(2099);

      final effFrom = DateTime(from.year, from.month, from.day);
      final effUntil = DateTime(until.year, until.month, until.day);

      final scheduleDay = (schedule['dayOfWeek'] as String)
          .trim()
          .toUpperCase();

      return scheduleDay == selectedDay &&
          (targetDate.isAtSameMomentAs(effFrom) ||
              (targetDate.isAfter(effFrom) && targetDate.isBefore(effUntil)) ||
              targetDate.isAtSameMomentAs(effUntil));
    }).toList();

    // Sort by startTime
    filtered.sort(
      (a, b) => (a['startTime'] as String).compareTo(b['startTime'] as String),
    );
    state = state.copyWith(filteredSchedules: filtered);
  }

  String _getDayOfWeekName(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'MONDAY';
      case DateTime.tuesday:
        return 'TUESDAY';
      case DateTime.wednesday:
        return 'WEDNESDAY';
      case DateTime.thursday:
        return 'THURSDAY';
      case DateTime.friday:
        return 'FRIDAY';
      case DateTime.saturday:
        return 'SATURDAY';
      case DateTime.sunday:
        return 'SUNDAY';
      default:
        return '';
    }
  }

  Future<bool> bookAppointment(
    String doctorId,
    Map<String, dynamic> data,
  ) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref
          .read(doctorRepositoryProvider)
          .bookConsultation(doctorId, data);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<void> fetchOwnSchedules() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref.read(doctorRepositoryProvider).schedules();
      state = state.copyWith(isLoading: false, schedules: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> addScheduleSlot(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _ref.read(doctorRepositoryProvider).registerSchedule(data);
      await fetchOwnSchedules();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> removeScheduleSlot(String scheduleId) async {
    try {
      await _ref.read(doctorRepositoryProvider).deleteSchedule(scheduleId);
      final updated = state.schedules
          .where((s) => s['scheduleId'] != scheduleId)
          .toList();
      state = state.copyWith(schedules: updated);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<void> loadConsultationDetails(String consultationId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final details = await _ref
          .read(doctorRepositoryProvider)
          .getConsultationDetails(consultationId);
      state = state.copyWith(isLoading: false, selectedConsultation: details);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
}

final doctorProvider = StateNotifierProvider<DoctorNotifier, DoctorState>((
  ref,
) {
  return DoctorNotifier(ref);
});
