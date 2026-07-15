import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../providers/auth_provider.dart';
import '../../providers/health_provider.dart';

class MedicationAdherenceScreen extends ConsumerStatefulWidget {
  const MedicationAdherenceScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<MedicationAdherenceScreen> createState() => _MedicationAdherenceScreenState();
}

class _MedicationAdherenceScreenState extends ConsumerState<MedicationAdherenceScreen> {
  final _reasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final user = ref.read(authProvider).user;
      final patientId = user?.patientId;
      if (patientId != null) {
        ref.read(healthProvider.notifier).fetchPrescriptions(patientId);
      }
    });
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _showAdherenceOptionsDialog(dynamic prescription, String patientId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(prescription.medicationName),
          content: Text('Log medication intake for dosage: ${prescription.dosage}?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showSkippedReasonDialog(prescription, patientId);
              },
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Mark Skipped'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await ref.read(healthProvider.notifier).logAdherence(
                      prescriptionId: prescription.prescriptionId!,
                      taken: true,
                      patientId: patientId,
                    );
              },
              child: const Text('Mark Taken'),
            ),
          ],
        );
      },
    );
  }

  void _showSkippedReasonDialog(dynamic prescription, String patientId) {
    _reasonController.clear();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Log Skipped Dose'),
          content: TextField(
            controller: _reasonController,
            decoration: const InputDecoration(hintText: 'Enter reason (e.g. side effects, forgot)'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_reasonController.text.trim().isNotEmpty) {
                  Navigator.pop(context);
                  await ref.read(healthProvider.notifier).logAdherence(
                        prescriptionId: prescription.prescriptionId!,
                        taken: false,
                        skippedReason: _reasonController.text.trim(),
                        patientId: patientId,
                      );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Confirm Skip'),
            )
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final state = ref.watch(healthProvider);
    final patientId = user?.patientId;

    if (patientId == null || patientId.isEmpty) {
      return const Scaffold(
        body: EmptyStateWidget(
          title: 'Not Registered as Patient',
          description: 'Medication adherence logs are only available to complete patient accounts.',
          icon: Icons.lock_outline_rounded,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Medication Adherence')),
      body: state.isLoading
          ? const LoadingWidget(message: 'Loading Active Prescriptions...')
          : state.prescriptions.isEmpty
              ? const EmptyStateWidget(
                  title: 'No Prescriptions Logged',
                  description: 'Any medications prescribed during doctor visits will show up here.',
                  icon: Icons.medication_liquid_rounded,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: state.prescriptions.length,
                  itemBuilder: (context, index) {
                    final p = state.prescriptions[index];
                    final duration = p.durationDays != null && p.durationDays!.isNotEmpty ? '${p.durationDays} days' : 'As needed';
                    final refills = p.refillsAllowed > 0 ? '${p.refillsAllowed} Refills' : 'No refills';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.textPrimary.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        onTap: () => _showAdherenceOptionsDialog(p, patientId),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.vaccines_rounded, color: AppColors.primary),
                        ),
                        title: Text(
                          p.medicationName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Dosage: ${p.dosage} (${p.frequency})\nDuration: $duration • Refills: $refills',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textSecondary),
                      ),
                    );
                  },
                ),
    );
  }
}
