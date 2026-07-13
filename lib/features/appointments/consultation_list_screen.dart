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
      appBar: AppBar(title: const Text('Chat Conversations')),
      body: apptState.isLoading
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
                    : (appt['doctor']?['specialization'] ?? 'Primary Care');

                final date = DateTime.tryParse(appt['scheduledAt'] ?? '');
                final timeStr = date != null
                    ? DateFormat('hh:mm a • MMM d').format(date)
                    : 'N/A';

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    onTap: () {
                      if (consultationId.isNotEmpty) {
                        context.push('/layout/chat/$consultationId');
                      }
                    },
                    leading: CircleAvatar(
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
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('$peerSpec • $timeStr'),
                    trailing: const Icon(
                      Icons.chat_bubble_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                );
              },
            ),
    );
  }
}
