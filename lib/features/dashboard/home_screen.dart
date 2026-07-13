import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import 'home_doctor_screen.dart';
import 'home_patient_screen.dart';
import '../../core/widgets/loading_widget.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    if (authState.isLoading || authState.user == null) {
      return const Scaffold(
        body: LoadingWidget(message: 'Retrieving Account Profiles...'),
      );
    }

    if (authState.user!.role.trim().toUpperCase() == 'DOCTOR') {
      return const HomeDoctorScreen();
    } else {
      return const HomePatientScreen();
    }
  }
}
