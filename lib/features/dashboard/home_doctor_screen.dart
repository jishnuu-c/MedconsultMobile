import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/patient_provider.dart';
import '../../providers/appointment_provider.dart';

class HomeDoctorScreen extends ConsumerStatefulWidget {
  const HomeDoctorScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HomeDoctorScreen> createState() => _HomeDoctorScreenState();
}

class _HomeDoctorScreenState extends ConsumerState<HomeDoctorScreen> {
  String _selectedPriority = 'NORMAL';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(patientProvider.notifier).fetchPatientsByDoctor();
      ref.read(appointmentProvider.notifier).fetchTodayAppointments();
    });
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'D';
    return name
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .join()
        .toUpperCase();
  }

  void _showPatientDetailsBottomSheet(dynamic patient) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final dob = patient.dateOfBirth ?? 'N/A';
        final gender = patient.gender ?? 'N/A';
        final bloodType = patient.bloodType ?? 'N/A';
        final allergies =
            (patient.allergies as List<dynamic>?)?.join(', ') ?? 'None';
        final conditions =
            (patient.chronicConditions as List<dynamic>?)?.join(', ') ?? 'None';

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
                    Expanded(
                      child: Text(
                        patient.fullName,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDetailRow('Patient Code', patient.patientCode ?? 'N/A'),
                _buildDetailRow('Date of Birth', dob),
                _buildDetailRow('Gender', gender),
                _buildDetailRow('Blood Type', bloodType),
                _buildDetailRow('Allergies', allergies),
                _buildDetailRow('Chronic Conditions', conditions),
                _buildDetailRow(
                  'Insurance Policy',
                  patient.insurancePolicyNo ?? 'N/A',
                ),
                _buildDetailRow(
                  'Emergency Contact',
                  '${patient.emergencyContactName ?? "N/A"} (${patient.emergencyContactPhone ?? "N/A"})',
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          context.push(
                            '/layout/all-lab-results/${patient.patientId}',
                          );
                        },
                        child: const Text('View Lab Results'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          // Redirect to patient vitals history
                          context.push(
                            '/layout/show-vitals',
                          ); // placeholder for history
                        },
                        child: const Text('Vitals Log'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAppointmentBottomSheet(dynamic appt) {
    _selectedPriority = appt['priority'] ?? 'NORMAL';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final patientName =
                appt['patient']?['user']?['fullName'] ?? 'Patient';
            final notes = appt['notes'] ?? 'None';
            final type = appt['appointmentType'] ?? 'General';
            final date = DateTime.tryParse(appt['scheduledAt'] ?? '');
            final timeStr = date != null
                ? DateFormat('hh:mm a').format(date)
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
                            fontWeight: FontWeight.w800,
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
                    _buildDetailRow('Type', type),
                    _buildDetailRow('Scheduled Time', timeStr),
                    _buildDetailRow('Notes/Reason', notes),
                    const SizedBox(height: 16),

                    const Text(
                      'Set Priority',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: _selectedPriority,
                      items: ['NORMAL', 'HIGH', 'URGENT', 'CRITICAL'].map((p) {
                        return DropdownMenuItem(value: p, child: Text(p));
                      }).toList(),
                      onChanged: (val) {
                        setModalState(() => _selectedPriority = val!);
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final notifier = ref.read(
                                appointmentProvider.notifier,
                              );
                              await notifier.updateStatus(
                                appt['appointmentId'].toString(),
                                'CONFIRMED',
                                _selectedPriority,
                              );
                              if (mounted) Navigator.pop(context);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.success,
                            ),
                            child: const Text('Confirm'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final notifier = ref.read(
                                appointmentProvider.notifier,
                              );
                              await notifier.updateStatus(
                                appt['appointmentId'].toString(),
                                'COMPLETED',
                                _selectedPriority,
                              );
                              if (mounted) Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                            ),
                            child: const Text('Complete'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              _showCancelReasonDialog(
                                appt['appointmentId'].toString(),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                            ),
                            child: const Text('Cancel Appointment'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              final consultationId =
                                  appt['consultationId']?.toString() ??
                                  appt['appointmentId']?.toString();
                              if (consultationId != null) {
                                context.push('/layout/chat/$consultationId');
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.info,
                            ),
                            child: const Text('Enter Chat'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showCancelReasonDialog(String appointmentId) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Cancel Appointment'),
          content: TextField(
            controller: reasonController,
            decoration: const InputDecoration(
              hintText: 'Enter reason for cancellation',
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
                  await ref
                      .read(appointmentProvider.notifier)
                      .cancelAppointment(
                        appointmentId,
                        reasonController.text.trim(),
                      );
                  if (mounted) Navigator.pop(context);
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
                fontWeight: FontWeight.w500,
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
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final patientState = ref.watch(patientProvider);
    final apptState = ref.watch(appointmentProvider);

    final activePatientsCount = patientState.patients.length;
    final todayConsultsCount = apptState.appointments.length;
    final pendingCount = apptState.appointments
        .where((a) => a['status'] == 'SCHEDULED')
        .length;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, Dr. ${user?.fullName.split(" ").last ?? "Physician"}',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'MedConsult Provider Portal • Today: ${DateFormat("MMM dd").format(DateTime.now())}',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
              const SizedBox(height: 24),

              // Stats Grid
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.8,
                children: [
                  _buildStatCard(
                    'Patients',
                    '$activePatientsCount',
                    Icons.people_rounded,
                  ),
                  _buildStatCard(
                    'Today Consults',
                    '$todayConsultsCount',
                    Icons.assignment_outlined,
                  ),
                  _buildStatCard(
                    'Pending',
                    '$pendingCount',
                    Icons.pending_actions_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Appointments List
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Today's Schedule",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.primary,
                    ),
                    onPressed: () => ref
                        .read(appointmentProvider.notifier)
                        .fetchTodayAppointments(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (apptState.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (apptState.appointments.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text(
                      'No consultations booked for today',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: apptState.appointments.length,
                  itemBuilder: (context, index) {
                    final appt = apptState.appointments[index];
                    final patientName =
                        appt['patient']?['user']?['fullName'] ?? 'Patient';
                    final date = DateTime.tryParse(appt['scheduledAt'] ?? '');
                    final timeStr = date != null
                        ? DateFormat('hh:mm a').format(date)
                        : 'N/A';
                    final status = appt['status']?.toString() ?? 'SCHEDULED';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        onTap: () => _showAppointmentBottomSheet(appt),
                        title: Text(
                          patientName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${appt['appointmentType'] ?? "General"} • $timeStr',
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(status).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              color: _getStatusColor(status),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 28),

              // Active Patients List
              const Text(
                "My Patients",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (patientState.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (patientState.patients.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Center(
                    child: Text(
                      'No active patient profiles linked to your panel',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: patientState.patients.length,
                  itemBuilder: (context, index) {
                    final patient = patientState.patients[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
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
                          'Gender: ${patient.gender ?? "N/A"} • Blood Group: ${patient.bloodType ?? "N/A"}',
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                        ),
                        onTap: () => _showPatientDetailsBottomSheet(patient),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Container(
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
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.primary, size: 18),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
