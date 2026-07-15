import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// ShellWrapper
import '../features/dashboard/layout_wrapper.dart';

// Screens
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/auth/patient_register_screen.dart';
import '../features/auth/doctor_register_screen.dart';

import '../features/dashboard/home_screen.dart';
import '../features/chat/chat_screen.dart';
import '../features/doctors/doctor_list_screen.dart';
import '../features/doctors/doctor_profile_screen.dart';
import '../features/doctors/booking_schedule_screen.dart';
import '../features/adherence/medication_adherence_screen.dart';
import '../features/patients/vitals_detail_screen.dart';
import '../features/patients/vitals_record_screen.dart';
import '../features/patients/lab_result_form_screen.dart';
import '../features/patients/lab_results_landing_screen.dart';
import '../features/patients/lab_results_list_screen.dart';
import '../features/appointments/appointment_list_screen.dart';
import '../features/doctors/doctor_schedules_screen.dart';
import '../features/doctors/add_schedule_screen.dart';
import '../features/appointments/consultation_list_screen.dart';
import '../features/prescription/prescription_form_screen.dart';
import '../features/case_room/case_room_list_screen.dart';
import '../features/case_room/case_room_chat_screen.dart';
import '../features/profile/profile_screen.dart';

// Providers
import '../providers/auth_provider.dart';

// Bridges a Stream (here: the AuthNotifier's state stream) to a
// Listenable that GoRouter can use to re-run `redirect` WITHOUT
// rebuilding the whole GoRouter object.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

// NOTE: this used to do `ref.watch(authProvider)` and build a brand-new
// GoRouter every time auth state changed (e.g. every login-loading toggle,
// every profile update). That meant the router object itself was recreated
// mid-session -> the app would silently snap back to `initialLocation`
// ('/login', then redirected to '/layout/home'), wiping out whatever screen
// the user was actually on. Fixed by building the GoRouter ONCE (ref.read)
// and letting `refreshListenable` tell it when to re-check `redirect`.
final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.read(authProvider.notifier);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: GoRouterRefreshStream(authNotifier.stream),
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isLoggedIn = authState.isAuthenticated;
      final goingToLogin = state.matchedLocation == '/login';
      final goingToRegister = state.matchedLocation == '/register';

      if (!isLoggedIn && !goingToLogin && !goingToRegister) {
        return '/login';
      }
      if (isLoggedIn && (goingToLogin || goingToRegister)) {
        return '/layout/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/patient-register',
        builder: (context, state) => const PatientRegisterScreen(),
      ),
      GoRoute(
        path: '/dr-register',
        builder: (context, state) => const DoctorRegisterScreen(),
      ),

      // Drill-down / detail pages — these have their OWN AppBar with a
      // back arrow already built in. Kept OUTSIDE ShellRoute so
      // LayoutWrapper's "MedConsult" AppBar + drawer doesn't also stack
      // on top of them (that was causing a double appbar).
      GoRoute(
        path: '/layout/chat/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ChatScreen(consultationId: id);
        },
      ),
      GoRoute(
        path: '/layout/drprofile/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return DoctorProfileScreen(doctorId: id);
        },
      ),
      GoRoute(
        path: '/layout/schedule/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return BookingScheduleScreen(doctorId: id);
        },
      ),
      GoRoute(
        path: '/layout/add-vitals',
        builder: (context, state) => const VitalsRecordScreen(),
      ),
      GoRoute(
        path: '/layout/edit-vitals/:vitalId',
        builder: (context, state) {
          final id = state.pathParameters['vitalId'] ?? '';
          return VitalsRecordScreen(vitalId: id);
        },
      ),
      GoRoute(
        path: '/layout/add-lab-result',
        builder: (context, state) => const LabResultFormScreen(),
      ),
      GoRoute(
        path: '/layout/all-lab-results/:patientId',
        builder: (context, state) {
          final id = state.pathParameters['patientId'] ?? '';
          return LabResultsListScreen(patientId: id);
        },
      ),
      GoRoute(
        path: '/layout/add-schedule',
        builder: (context, state) => const AddScheduleScreen(),
      ),
      GoRoute(
        path: '/layout/prescription/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return PrescriptionFormScreen(consultationId: id);
        },
      ),
      GoRoute(
        path: '/layout/case-discussion/:consultationId/:caseId',
        builder: (context, state) {
          final consultationId = state.pathParameters['consultationId'] ?? '';
          final caseId = state.pathParameters['caseId'] ?? '';
          return CaseRoomChatScreen(
            consultationId: consultationId,
            caseId: caseId,
          );
        },
      ),

      // Shell layout subroutes — ONLY the pages reachable directly from the
      // drawer/bottom-nav stay here. These rely on LayoutWrapper's
      // "MedConsult" AppBar + drawer and should never show a back arrow.
      ShellRoute(
        builder: (context, state, child) {
          return LayoutWrapper(child: child);
        },
        routes: [
          GoRoute(
            path: '/layout/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/layout/doctors',
            builder: (context, state) => const DoctorListScreen(),
          ),
          GoRoute(
            path: '/layout/settings',
            builder: (context, state) => const MedicationAdherenceScreen(),
          ),
          GoRoute(
            path: '/layout/show-vitals',
            builder: (context, state) => const VitalsDetailScreen(),
          ),
          GoRoute(
            path: '/layout/lab-results',
            builder: (context, state) => const LabResultsLandingScreen(),
          ),
          GoRoute(
            path: '/layout/appointments',
            builder: (context, state) => const AppointmentListScreen(),
          ),
          GoRoute(
            path: '/layout/schedules',
            builder: (context, state) => const DoctorSchedulesScreen(),
          ),
          GoRoute(
            path: '/layout/chatlist',
            builder: (context, state) => const ConsultationListScreen(),
          ),
          GoRoute(
            path: '/layout/case-room-list',
            builder: (context, state) => const CaseRoomListScreen(),
          ),
          GoRoute(
            path: '/layout/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
});
