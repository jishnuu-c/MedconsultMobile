import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../providers/auth_provider.dart';
import '../../providers/appointment_provider.dart';

class AppointmentListScreen extends ConsumerStatefulWidget {
  const AppointmentListScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AppointmentListScreen> createState() =>
      _AppointmentListScreenState();
}

class _AppointmentListScreenState extends ConsumerState<AppointmentListScreen> {
  final _searchController = TextEditingController();

  // Backend sometimes returns patient as { user: { fullName } } (nested,
  // e.g. from the list endpoint) and sometimes as a flatter object with
  // fullName directly on it, or under a different key (e.g. detail
  // endpoint payloads). Try every shape instead of assuming one.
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

  String _searchQuery = '';
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(appointmentProvider.notifier).fetchAppointments(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() => _searchQuery = val);
    ref
        .read(appointmentProvider.notifier)
        .filterAppointments(val, _statusFilter);
  }

  void _onStatusChanged(String status) {
    setState(() => _statusFilter = status);
    ref
        .read(appointmentProvider.notifier)
        .filterAppointments(_searchQuery, status);
  }

  Future<void> _showAppointmentDetailsBottomSheet(dynamic appt) async {
    final appointmentId = appt['appointmentId']?.toString() ?? '';
    final doctorId = appt['doctorId']?.toString() ?? '';

    // Show a small loading dialog while we fetch full details.
    // (We deliberately do NOT rely on ref.watch inside the bottom sheet's
    // own builder below: showModalBottomSheet pushes a separate route, so
    // watching the provider from inside its builder does not cause that
    // route to rebuild when the fetch completes — it was getting stuck on
    // the spinner forever. Instead we fetch first, then open the sheet
    // with the data already available.)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    await ref
        .read(appointmentProvider.notifier)
        .fetchAppointmentById(doctorId, appointmentId);

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // close loading dialog

    final details = ref.read(appointmentProvider).selectedAppointment;
    if (details == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load appointment details')),
      );
      return;
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        // Declared once per modal (outside StatefulBuilder) so it survives
        // setModalState rebuilds while the doctor edits it via the dropdown.
        String currentPriority = details['priority'] ?? 'NORMAL';

        return StatefulBuilder(
          builder: (context, setModalState) {
            final role = ref.read(authProvider).user?.role ?? '';
            final isDoctor = role.toUpperCase() == 'DOCTOR';

            final patientName = _extractPatientName(details['patient']);
            final doctorName = details['doctor']?['name'] ?? 'Doctor';
            final notes = details['notes'] ?? 'No notes available';
            final type = details['appointmentType'] ?? 'General';
            final status = details['status'] ?? 'SCHEDULED';
            final duration = details['durationMinutes'];

            final date = DateTime.tryParse(details['scheduledAt'] ?? '');
            final timeStr = date != null
                ? DateFormat('dd MMM yyyy • hh:mm a').format(date)
                : 'N/A';

            return Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Appointment Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow('Patient', patientName),
                    _buildDetailRow('Doctor', 'Dr. $doctorName'),
                    _buildDetailRow('Type', type),
                    _buildDetailRow('Status', status),
                    _buildDetailRow('Date', timeStr),
                    _buildDetailRow(
                      'Location',
                      details['location'] ?? 'Virtual',
                    ),
                    _buildDetailRow('Duration', '${duration ?? '-'} mins'),
                    _buildDetailRow('Notes', notes),
                    if (details['cancelReason'] != null)
                      _buildDetailRow('Cancel Reason', details['cancelReason']),

                    // Priority — editable dropdown, doctor-only (matches Angular's
                    // <select [(ngModel)]="priority"> shown only when role === 'DOCTOR')
                    if (isDoctor) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Priority',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: currentPriority,
                        items: ['NORMAL', 'URGENT', 'CRITICAL'].map((p) {
                          return DropdownMenuItem(value: p, child: Text(p));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null)
                            setModalState(() => currentPriority = val);
                        },
                      ),
                    ] else
                      _buildDetailRow('Priority', currentPriority),

                    const SizedBox(height: 20),

                    if (status != 'COMPLETED' && status != 'CANCELLED') ...[
                      // Status-transition actions (Confirm / Complete / No Show)
                      // remain doctor-only, matching Angular's
                      // *ngIf="role === 'DOCTOR' && ...".
                      if (isDoctor) ...[
                        Row(
                          children: [
                            if (status == 'SCHEDULED')
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    final ok = await ref
                                        .read(appointmentProvider.notifier)
                                        .updateStatus(
                                          appointmentId,
                                          'CONFIRMED',
                                          currentPriority,
                                        );
                                    if (ok && mounted) Navigator.pop(context);
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.success,
                                  ),
                                  child: const Text('Confirm'),
                                ),
                              ),
                            if (status == 'CONFIRMED') ...[
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    final ok = await ref
                                        .read(appointmentProvider.notifier)
                                        .updateStatus(
                                          appointmentId,
                                          'COMPLETED',
                                          currentPriority,
                                        );
                                    if (ok && mounted) Navigator.pop(context);
                                  },
                                  child: const Text('Complete'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    final ok = await ref
                                        .read(appointmentProvider.notifier)
                                        .updateStatus(
                                          appointmentId,
                                          'NO_SHOW',
                                          currentPriority,
                                        );
                                    if (ok && mounted) Navigator.pop(context);
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                  ),
                                  child: const Text('No Show'),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      // Cancel + Chat are available to any role while the
                      // appointment is still active (matches Angular's
                      // Cancel button, which has no role restriction).
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                _showCancelDialog(appointmentId);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                              child: const Text('Cancel Visit'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(context);
                                final consultationId =
                                    details['consultationId']?.toString() ??
                                    appointmentId;
                                context.push('/layout/chat/$consultationId');
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.info,
                              ),
                              child: const Text('Consult Chat'),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      CustomButton(
                        text: 'Enter Chat Room',
                        onPressed: () {
                          Navigator.pop(context);
                          final consultationId =
                              details['consultationId']?.toString() ??
                              appointmentId;
                          context.push('/layout/chat/$consultationId');
                        },
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showCancelDialog(String appointmentId) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Cancel Appointment'),
          content: TextField(
            controller: reasonController,
            decoration: const InputDecoration(
              hintText: 'Enter cancellation notes...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (reasonController.text.trim().isNotEmpty) {
                  final ok = await ref
                      .read(appointmentProvider.notifier)
                      .cancelAppointment(
                        appointmentId,
                        reasonController.text.trim(),
                      );
                  if (ok && mounted) Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              child: const Text('Confirm Cancel'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'SCHEDULED':
        return AppColors.info;
      case 'CONFIRMED':
        return AppColors.success;
      case 'COMPLETED':
        return Colors.grey;
      case 'CANCELLED':
        return AppColors.error;
      case 'NO_SHOW':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appointmentProvider);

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
                'My Consultations',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          // Statistics Stats Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.primary.withOpacity(0.05),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatColumn('Today', state.todayCount),
                _buildStatColumn('Pending', state.pendingCount),
                _buildStatColumn('Finished', state.completedCount),
                _buildStatColumn('Cancelled', state.cancelledCount),
              ],
            ),
          ),

          // Search & Filter row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: const InputDecoration(
                    hintText: 'Search by patient...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text(
                      'Filter status:',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children:
                              [
                                '',
                                'SCHEDULED',
                                'CONFIRMED',
                                'COMPLETED',
                                'CANCELLED',
                                'NO_SHOW',
                              ].map((st) {
                                final isSelected = _statusFilter == st;
                                final label = st.isEmpty ? 'All' : st;
                                return GestureDetector(
                                  onTap: () => _onStatusChanged(st),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.surface,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.border,
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      label,
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: state.isLoading
                ? const LoadingWidget(message: 'Loading Consultations List...')
                : state.filteredAppointments.isEmpty
                ? const EmptyStateWidget(
                    title: 'No Appointments Found',
                    description:
                        'There are no consultation logs recorded in this query status.',
                    icon: Icons.calendar_today_rounded,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 8,
                    ),
                    itemCount: state.filteredAppointments.length,
                    itemBuilder: (context, index) {
                      final appt = state.filteredAppointments[index];
                      final patientName = _extractPatientName(appt['patient']);
                      final status = appt['status']?.toString() ?? 'SCHEDULED';

                      final date = DateTime.tryParse(appt['scheduledAt'] ?? '');
                      final timeStr = date != null
                          ? DateFormat('hh:mm a • MMM d').format(date)
                          : 'N/A';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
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
                            horizontal: 20,
                            vertical: 8,
                          ),
                          onTap: () => _showAppointmentDetailsBottomSheet(appt),
                          title: Text(
                            patientName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '${appt['appointmentType'] ?? "General"} • $timeStr',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(status).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              status,
                              style: TextStyle(
                                color: _getStatusColor(status),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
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

  Widget _buildStatColumn(String label, int val) {
    return Column(
      children: [
        Text(
          '$val',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
