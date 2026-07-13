import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'providers.dart';

class AppointmentState {
  final bool isLoading;
  final String? errorMessage;
  final List<dynamic> appointments;
  final List<dynamic> filteredAppointments;
  final Map<String, dynamic>? selectedAppointment;
  // The patient's single upcoming appointment, from GET /api/patients/next-appointment
  // (backend returns one object, not a list - see AppointmentRepository.getLatestAppointment)
  final Map<String, dynamic>? nextAppointment;

  // Dashboard / appointment statistics
  final int todayCount;
  final int pendingCount;
  final int completedCount;
  final int cancelledCount;

  AppointmentState({
    this.isLoading = false,
    this.errorMessage,
    this.appointments = const [],
    this.filteredAppointments = const [],
    this.selectedAppointment,
    this.nextAppointment,
    this.todayCount = 0,
    this.pendingCount = 0,
    this.completedCount = 0,
    this.cancelledCount = 0,
  });

  AppointmentState copyWith({
    bool? isLoading,
    String? errorMessage,
    List<dynamic>? appointments,
    List<dynamic>? filteredAppointments,
    Map<String, dynamic>? selectedAppointment,
    Map<String, dynamic>? nextAppointment,
    bool clearNextAppointment = false,
    int? todayCount,
    int? pendingCount,
    int? completedCount,
    int? cancelledCount,
  }) {
    return AppointmentState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      appointments: appointments ?? this.appointments,
      filteredAppointments: filteredAppointments ?? this.filteredAppointments,
      selectedAppointment: selectedAppointment ?? this.selectedAppointment,
      nextAppointment: clearNextAppointment
          ? null
          : (nextAppointment ?? this.nextAppointment),
      todayCount: todayCount ?? this.todayCount,
      pendingCount: pendingCount ?? this.pendingCount,
      completedCount: completedCount ?? this.completedCount,
      cancelledCount: cancelledCount ?? this.cancelledCount,
    );
  }
}

class AppointmentNotifier extends StateNotifier<AppointmentState> {
  final Ref _ref;

  AppointmentNotifier(this._ref) : super(AppointmentState());

  Future<void> fetchAppointments() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref
          .read(appointmentRepositoryProvider)
          .showAppointments();
      state = state.copyWith(
        isLoading: false,
        appointments: list,
        filteredAppointments: list,
      );
      calculateStats();
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> fetchTodayAppointments() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _ref
          .read(appointmentRepositoryProvider)
          .showTodayAppointments();
      state = state.copyWith(
        isLoading: false,
        appointments: list,
        filteredAppointments: list,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> fetchLatestAppointments() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final appt = await _ref
          .read(appointmentRepositoryProvider)
          .getLatestAppointment();
      state = state.copyWith(
        isLoading: false,
        nextAppointment: appt,
        clearNextAppointment: appt == null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> fetchAppointmentById(
    String doctorId,
    String appointmentId,
  ) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final appt = await _ref
          .read(appointmentRepositoryProvider)
          .showAppointmentsById(doctorId, appointmentId);
      state = state.copyWith(isLoading: false, selectedAppointment: appt);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<bool> updateStatus(
    String appointmentId,
    String status,
    String priority,
  ) async {
    try {
      final payload = {'status': status, 'priority': priority};
      await _ref
          .read(appointmentRepositoryProvider)
          .updateAppointment(appointmentId, payload);
      await fetchAppointments();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> cancelAppointment(String appointmentId, String reason) async {
    try {
      final payload = {'status': 'CANCELLED', 'cancelReason': reason};
      await _ref
          .read(appointmentRepositoryProvider)
          .updateAppointment(appointmentId, payload);
      await fetchAppointments();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  void filterAppointments(String search, String statusFilter) {
    final filtered = state.appointments.where((appt) {
      final patient = appt['patient'];
      String name = '';
      if (patient is Map) {
        final nested = patient['user'];
        if (nested is Map && nested['fullName'] != null) {
          name = nested['fullName'].toString();
        } else if (patient['fullName'] != null) {
          name = patient['fullName'].toString();
        } else if (patient['name'] != null) {
          name = patient['name'].toString();
        }
      }
      final matchesSearch = name.toLowerCase().contains(search.toLowerCase());
      final matchesStatus =
          statusFilter.isEmpty || appt['status'] == statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();
    state = state.copyWith(filteredAppointments: filtered);
  }

  void calculateStats() {
    final today = DateTime.now();
    final todayStr =
        "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";

    final todayCount = state.appointments.where((a) {
      final scheduledAt = a['scheduledAt']?.toString() ?? '';
      return scheduledAt.startsWith(todayStr);
    }).length;

    final pendingCount = state.appointments
        .where((a) => a['status'] == 'SCHEDULED')
        .length;
    final completedCount = state.appointments
        .where((a) => a['status'] == 'COMPLETED')
        .length;
    final cancelledCount = state.appointments
        .where((a) => a['status'] == 'CANCELLED')
        .length;

    state = state.copyWith(
      todayCount: todayCount,
      pendingCount: pendingCount,
      completedCount: completedCount,
      cancelledCount: cancelledCount,
    );
  }
}

final appointmentProvider =
    StateNotifierProvider<AppointmentNotifier, AppointmentState>((ref) {
      return AppointmentNotifier(ref);
    });
