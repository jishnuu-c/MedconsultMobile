import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../providers/auth_provider.dart';
import '../../providers/patient_provider.dart';
import 'lab_results_list_screen.dart';

class LabResultsLandingScreen extends ConsumerStatefulWidget {
  const LabResultsLandingScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<LabResultsLandingScreen> createState() =>
      _LabResultsLandingScreenState();
}

class _LabResultsLandingScreenState
    extends ConsumerState<LabResultsLandingScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final role = ref.read(authProvider).user?.role.trim().toUpperCase() ?? '';
      if (role == 'DOCTOR') {
        ref.read(patientProvider.notifier).fetchPatientsByDoctor();
      }
    });
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'P';
    return name
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .join()
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final patientState = ref.watch(patientProvider);

    if (user == null) {
      return const Scaffold(
        body: LoadingWidget(message: 'Syncing User details...'),
      );
    }

    final isDoctor = user.role.trim().toUpperCase() == 'DOCTOR';

    if (!isDoctor) {
      // Patient: Load results directly for their own patientId.
      // This route lives inside ShellRoute, so LayoutWrapper already
      // renders the "MedConsult" AppBar + drawer — no nested appbar,
      // no back arrow needed here.
      return LabResultsListScreen(
        patientId: user.patientId ?? '',
        showBackButton: false,
        showAppBar: false,
      );
    }

    // Doctor: Show list of linked patients to view their lab results.
    // No own AppBar here either — ShellRoute/LayoutWrapper already
    // renders the "MedConsult" AppBar + drawer.
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/layout/add-lab-result'),
        child: const Icon(Icons.add_chart_rounded),
      ),
      body: patientState.isLoading
          ? const LoadingWidget(message: 'Loading Doctor Directory...')
          : patientState.errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      patientState.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.error),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => ref
                          .read(patientProvider.notifier)
                          .fetchPatientsByDoctor(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : patientState.patients.isEmpty
          ? const EmptyStateWidget(
              title: 'No Linked Patients',
              description:
                  'Select diagnostic reviews inside your patient profiles panel.',
              icon: Icons.science_outlined,
            )
          : ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: patientState.patients.length,
              itemBuilder: (context, index) {
                final patient = patientState.patients[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      child: Text(
                        _getInitials(patient.fullName),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      patient.fullName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Gender: ${patient.gender ?? "N/A"} • Blood Type: ${patient.bloodType ?? "N/A"}',
                    ),
                    trailing: const Icon(
                      Icons.science_outlined,
                      color: AppColors.primary,
                    ),
                    onTap: () => context.push(
                      '/layout/all-lab-results/${patient.patientId}',
                    ),
                  ),
                );
              },
            ),
    );
  }
}
