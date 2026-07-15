import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/vitals_provider.dart';
import '../../providers/appointment_provider.dart';

class HomePatientScreen extends ConsumerStatefulWidget {
  const HomePatientScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<HomePatientScreen> createState() => _HomePatientScreenState();
}

class _HomePatientScreenState extends ConsumerState<HomePatientScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(vitalsProvider.notifier).fetchLatestVitals();
      ref.read(appointmentProvider.notifier).fetchLatestAppointments();
    });
  }

  Map<String, dynamic> _getVitalStatus(String key, double? value) {
    if (value == null || value == 0.0) {
      return {
        'label': 'N/A',
        'color': AppColors.textSecondary,
        'bgColor': AppColors.border,
      };
    }

    final ranges = {
      'heartRateBpm': {'min': 60.0, 'max': 100.0},
      'bpSystolic': {'min': 90.0, 'max': 140.0},
      'bpDiastolic': {'min': 60.0, 'max': 90.0},
      'spo2Percent': {'min': 95.0, 'max': 100.0},
      'temperatureC': {'min': 36.1, 'max': 37.2},
      'bloodGlucoseMmol': {'min': 3.9, 'max': 7.8},
      'bmi': {'min': 18.5, 'max': 24.9},
    };

    final range = ranges[key];
    if (range == null)
      return {
        'label': 'N/A',
        'color': AppColors.textSecondary,
        'bgColor': AppColors.border,
      };

    final min = range['min']!;
    final max = range['max']!;

    if (value < min || value > max) {
      return {
        'label': 'Abnormal',
        'color': AppColors.error,
        'bgColor': AppColors.error.withOpacity(0.1),
      };
    }
    if (value >= max * 0.93) {
      return {
        'label': 'Borderline',
        'color': AppColors.warning,
        'bgColor': AppColors.warning.withOpacity(0.1),
      };
    }
    return {
      'label': 'Normal',
      'color': AppColors.success,
      'bgColor': AppColors.success.withOpacity(0.1),
    };
  }

  String _getBMILabel(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25.0) return 'Normal';
    if (bmi < 30.0) return 'Overweight';
    return 'Obese';
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    debugPrint('🖼️ RAW profilePhoto value: "${user?.profilePhoto}"');
    final vitalsState = ref.watch(vitalsProvider);
    final apptState = ref.watch(appointmentProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Greeting
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hello, ${user?.fullName ?? "Patient"}',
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
                          'Dashboard • ${DateFormat("MMM dd, yyyy").format(DateTime.now())}',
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
              const SizedBox(height: 28),

              // Upcoming Appointment
              const Text(
                'Upcoming Consultation',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (apptState.isLoading)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (apptState.nextAppointment == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          color: AppColors.primary.withOpacity(0.6),
                          size: 36,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'No Appointments Scheduled',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                'Need to see a doctor?',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push('/layout/doctors'),
                          child: const Text('Book Now'),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Builder(
                  builder: (context) {
                    final nextAppt = apptState.nextAppointment!;
                    final docName =
                        nextAppt['doctor']?['doctorCode'] ??
                        nextAppt['doctor']?['name'] ??
                        'Doctor';
                    final date = DateTime.tryParse(
                      nextAppt['scheduledAt'] ?? '',
                    );
                    final dateStr = date != null
                        ? DateFormat('EEEE, MMM d, yyyy h:mm a').format(date)
                        : 'N/A';

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.medical_services_outlined,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Dr. $docName',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        nextAppt['doctor']?['specialization'] ??
                                            'Primary Care Specialist',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () {
                                    final consultationId =
                                        nextAppt['consultationId']
                                            ?.toString() ??
                                        nextAppt['appointmentId']?.toString();
                                    if (consultationId != null) {
                                      context.push(
                                        '/layout/chat/$consultationId',
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                            const Divider(height: 24, color: AppColors.border),
                            Row(
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  dateStr,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 28),

              // Vitals Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Latest Health Vitals',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  TextButton(
                    onPressed: () => context.push('/layout/show-vitals'),
                    child: const Text('View History'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (vitalsState.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (vitalsState.latestVitals == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.monitor_heart_rounded,
                          size: 40,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No Vitals Recorded Yet',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Record your vitals to keep track of your health parameters.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => context.push('/layout/add-vitals'),
                          child: const Text('Add Vitals'),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.05,
                  children: [
                    _buildVitalCard(
                      'Heart Rate',
                      '${vitalsState.latestVitals!.heartRateBpm.toInt()}',
                      'bpm',
                      _getVitalStatus(
                        'heartRateBpm',
                        vitalsState.latestVitals!.heartRateBpm,
                      ),
                      Icons.favorite_rounded,
                    ),
                    _buildVitalCard(
                      'Blood Pressure',
                      '${vitalsState.latestVitals!.bpSystolic.toInt()}/${vitalsState.latestVitals!.bpDiastolic.toInt()}',
                      'mmHg',
                      _getVitalStatus(
                        'bpSystolic',
                        vitalsState.latestVitals!.bpSystolic,
                      ),
                      Icons.bloodtype_rounded,
                    ),
                    _buildVitalCard(
                      'Oxygen Level',
                      '${vitalsState.latestVitals!.spo2Percent.toInt()}',
                      '%',
                      _getVitalStatus(
                        'spo2Percent',
                        vitalsState.latestVitals!.spo2Percent,
                      ),
                      Icons.bubble_chart_rounded,
                    ),
                    _buildVitalCard(
                      'Temperature',
                      '${vitalsState.latestVitals!.temperatureC}',
                      '°C',
                      _getVitalStatus(
                        'temperatureC',
                        vitalsState.latestVitals!.temperatureC,
                      ),
                      Icons.thermostat_rounded,
                    ),
                    _buildVitalCard(
                      'Blood Glucose',
                      '${vitalsState.latestVitals!.bloodGlucoseMmol}',
                      'mmol/L',
                      _getVitalStatus(
                        'bloodGlucoseMmol',
                        vitalsState.latestVitals!.bloodGlucoseMmol,
                      ),
                      Icons.science_outlined,
                    ),
                    _buildVitalCard(
                      'BMI Status',
                      '${vitalsState.latestVitals!.bmi}',
                      _getBMILabel(vitalsState.latestVitals!.bmi),
                      _getVitalStatus('bmi', vitalsState.latestVitals!.bmi),
                      Icons.monitor_weight_outlined,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVitalCard(
    String name,
    String value,
    String unit,
    Map<String, dynamic> status,
    IconData icon,
  ) {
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
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 18),
                ),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: status['bgColor'] as Color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      status['label'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: status['color'] as Color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  textBaseline: TextBaseline.alphabetic,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        unit,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
