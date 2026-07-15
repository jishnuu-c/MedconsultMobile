import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../providers/auth_provider.dart';
import '../../providers/appointment_provider.dart';

class ConsultationListScreen extends ConsumerStatefulWidget {
  const ConsultationListScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ConsultationListScreen> createState() =>
      _ConsultationListScreenState();
}

class _ConsultationListScreenState
    extends ConsumerState<ConsultationListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(appointmentProvider.notifier).fetchAppointments(),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'P';
    return name
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .join()
        .toUpperCase();
  }

  // Same defensive extraction as appointment_list_screen.dart — backend
  // returns patient as either { user: { fullName } } or a flatter shape.
  String _extractPatientName(dynamic patient) {
    if (patient == null) return 'Patient';
    if (patient is String && patient.isNotEmpty) return patient;
    if (patient is Map) {
      final nested = patient['user'];
      if (nested is Map &&
          (nested['fullName'] as String?)?.isNotEmpty == true) {
        return nested['fullName'] as String;
      }
      if ((patient['fullName'] as String?)?.isNotEmpty == true) {
        return patient['fullName'] as String;
      }
      if ((patient['name'] as String?)?.isNotEmpty == true) {
        return patient['name'] as String;
      }
    }
    return 'Patient';
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final apptState = ref.watch(appointmentProvider);
    final isDoctor = authState.user?.role.trim().toUpperCase() == 'DOCTOR';

    // Show only CONFIRMED appointments for chat entries matching Angular
    final confirmed = apptState.appointments
        .where((a) => a['status'] == 'CONFIRMED')
        .toList();

    return Scaffold(
      body: Column(
        children: [
          // Title (replaces the old AppBar) — this screen stays inside
          // the ShellRoute for bottom-nav; MedConsult AppBar already
          // shows above from LayoutWrapper.
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Chat Conversations',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Expanded(
            child: apptState.isLoading
                ? const LoadingWidget(message: 'Loading Chat Rooms...')
                : confirmed.isEmpty
                ? const EmptyStateWidget(
                    title: 'No Active Chats',
                    description:
                        'Only confirmed appointments have active chat rooms.',
                    icon: Icons.chat_bubble_outline_rounded,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: confirmed.length,
                    itemBuilder: (context, index) {
                      final appt = confirmed[index];
                      final consultationId =
                          appt['consultationId']?.toString() ??
                          appt['appointmentId']?.toString() ??
                          '';

                      final peerName = isDoctor
                          ? _extractPatientName(appt['patient'])
                          : 'Dr. ${appt['doctor']?['name'] ?? "Doctor"}';

                      final peerSpec = isDoctor
                          ? 'Patient Account'
                          : (appt['doctor']?['specialization'] ??
                                'Primary Care');

                      final date = DateTime.tryParse(appt['scheduledAt'] ?? '');
                      final timeStr = date != null
                          ? DateFormat('hh:mm a • MMM d').format(date)
                          : 'N/A';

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
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          onTap: () {
                            if (consultationId.isNotEmpty) {
                              context.push('/layout/chat/$consultationId');
                            }
                          },
                          leading: CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.primary.withOpacity(0.1),
                            child: Text(
                              _getInitials(peerName),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            peerName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '$peerSpec • $timeStr',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chat_bubble_rounded,
                              color: AppColors.primary,
                              size: 18,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
