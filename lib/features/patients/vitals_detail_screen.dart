import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../providers/vitals_provider.dart';

class VitalsDetailScreen extends ConsumerStatefulWidget {
  const VitalsDetailScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<VitalsDetailScreen> createState() => _VitalsDetailScreenState();
}

class _VitalsDetailScreenState extends ConsumerState<VitalsDetailScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(vitalsProvider.notifier).fetchLatestVitals(),
    );
  }

  Map<String, dynamic> _getBpStatus(double s, double d) {
    if (s < 120 && d < 80)
      return {
        'label': 'Normal',
        'color': AppColors.success,
        'bgColor': AppColors.success.withOpacity(0.1),
      };
    if (s < 130 && d < 80)
      return {
        'label': 'Elevated',
        'color': AppColors.warning,
        'bgColor': AppColors.warning.withOpacity(0.1),
      };
    if (s < 140 || d < 90)
      return {
        'label': 'High Stage 1',
        'color': AppColors.warning,
        'bgColor': AppColors.warning.withOpacity(0.1),
      };
    return {
      'label': 'High Stage 2',
      'color': AppColors.error,
      'bgColor': AppColors.error.withOpacity(0.1),
    };
  }

  Map<String, dynamic> _getHrStatus(double hr) {
    if (hr >= 60 && hr <= 100)
      return {
        'label': 'Normal',
        'color': AppColors.success,
        'bgColor': AppColors.success.withOpacity(0.1),
      };
    if (hr >= 50 && hr < 60)
      return {
        'label': 'Low',
        'color': AppColors.warning,
        'bgColor': AppColors.warning.withOpacity(0.1),
      };
    return {
      'label': 'Critical',
      'color': AppColors.error,
      'bgColor': AppColors.error.withOpacity(0.1),
    };
  }

  Map<String, dynamic> _getSpo2Status(double s) {
    if (s >= 95)
      return {
        'label': 'Normal',
        'color': AppColors.success,
        'bgColor': AppColors.success.withOpacity(0.1),
      };
    if (s >= 90 && s < 95)
      return {
        'label': 'Low',
        'color': AppColors.warning,
        'bgColor': AppColors.warning.withOpacity(0.1),
      };
    return {
      'label': 'Critical',
      'color': AppColors.error,
      'bgColor': AppColors.error.withOpacity(0.1),
    };
  }

  Map<String, dynamic> _getTempStatus(double t) {
    if (t >= 36.1 && t <= 37.2)
      return {
        'label': 'Normal',
        'color': AppColors.success,
        'bgColor': AppColors.success.withOpacity(0.1),
      };
    if (t > 37.2 && t <= 38.0)
      return {
        'label': 'Mild Fever',
        'color': AppColors.warning,
        'bgColor': AppColors.warning.withOpacity(0.1),
      };
    return {
      'label': 'Fever',
      'color': AppColors.error,
      'bgColor': AppColors.error.withOpacity(0.1),
    };
  }

  Map<String, dynamic> _getGlucoseStatus(double g) {
    if (g >= 3.9 && g <= 5.6)
      return {
        'label': 'Normal',
        'color': AppColors.success,
        'bgColor': AppColors.success.withOpacity(0.1),
      };
    if (g > 5.6 && g <= 7.0)
      return {
        'label': 'Pre-diabetic',
        'color': AppColors.warning,
        'bgColor': AppColors.warning.withOpacity(0.1),
      };
    return {
      'label': 'High',
      'color': AppColors.error,
      'bgColor': AppColors.error.withOpacity(0.1),
    };
  }

  Map<String, dynamic> _getBmiStatus(double b) {
    if (b >= 18.5 && b < 25.0)
      return {
        'label': 'Normal',
        'color': AppColors.success,
        'bgColor': AppColors.success.withOpacity(0.1),
      };
    if (b >= 25.0 && b < 30.0)
      return {
        'label': 'Overweight',
        'color': AppColors.warning,
        'bgColor': AppColors.warning.withOpacity(0.1),
      };
    return {
      'label': 'Obese',
      'color': AppColors.error,
      'bgColor': AppColors.error.withOpacity(0.1),
    };
  }

  @override
  Widget build(BuildContext context) {
    final vitalsState = ref.watch(vitalsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Health Vitals'),
        actions: [
          if (vitalsState.latestVitals != null)
            IconButton(
              icon: const Icon(Icons.edit_rounded, color: AppColors.primary),
              onPressed: () {
                context.push(
                  '/layout/edit-vitals/${vitalsState.latestVitals!.vitalId}',
                );
              },
            ),
        ],
      ),
      body: vitalsState.isLoading
          ? const LoadingWidget(message: 'Loading Latest Vitals...')
          : vitalsState.latestVitals == null
          ? EmptyStateWidget(
              title: 'No Vitals Found',
              description:
                  'Track your temperature, weight, blood glucose and other key stats regularly.',
              icon: Icons.monitor_heart_rounded,
              buttonText: 'Add Vitals',
              onButtonPressed: () => context.push('/layout/add-vitals'),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  _buildDetailedCard(
                    'Heart Rate',
                    '${vitalsState.latestVitals!.heartRateBpm.toInt()}',
                    'bpm',
                    'Resting pulse rate of blood pumps.',
                    _getHrStatus(vitalsState.latestVitals!.heartRateBpm),
                    Icons.favorite_rounded,
                  ),
                  _buildDetailedCard(
                    'Blood Pressure',
                    '${vitalsState.latestVitals!.bpSystolic.toInt()}/${vitalsState.latestVitals!.bpDiastolic.toInt()}',
                    'mmHg',
                    'Systolic (contracting) / Diastolic (resting) readings.',
                    _getBpStatus(
                      vitalsState.latestVitals!.bpSystolic,
                      vitalsState.latestVitals!.bpDiastolic,
                    ),
                    Icons.bloodtype_rounded,
                  ),
                  _buildDetailedCard(
                    'Blood Oxygen (SpO2)',
                    '${vitalsState.latestVitals!.spo2Percent.toInt()}',
                    '%',
                    'Oxygen saturation levels in red blood cells.',
                    _getSpo2Status(vitalsState.latestVitals!.spo2Percent),
                    Icons.bubble_chart_rounded,
                  ),
                  _buildDetailedCard(
                    'Temperature',
                    '${vitalsState.latestVitals!.temperatureC}',
                    '°C',
                    'Normal internal body temperature readings.',
                    _getTempStatus(vitalsState.latestVitals!.temperatureC),
                    Icons.thermostat_rounded,
                  ),
                  _buildDetailedCard(
                    'Blood Glucose',
                    '${vitalsState.latestVitals!.bloodGlucoseMmol}',
                    'mmol/L',
                    'Estimated blood sugar readings (fasting/meals).',
                    _getGlucoseStatus(
                      vitalsState.latestVitals!.bloodGlucoseMmol,
                    ),
                    Icons.science_outlined,
                  ),
                  _buildDetailedCard(
                    'Body Mass Index (BMI)',
                    '${vitalsState.latestVitals!.bmi}',
                    'kg/m²',
                    'Ratio calculations for weight-to-height categories.',
                    _getBmiStatus(vitalsState.latestVitals!.bmi),
                    Icons.monitor_weight_outlined,
                  ),
                ],
              ),
            ),
      floatingActionButton: vitalsState.latestVitals == null
          ? null
          : FloatingActionButton(
              onPressed: () => context.push('/layout/add-vitals'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildDetailedCard(
    String title,
    String value,
    String unit,
    String description,
    Map<String, dynamic> status,
    IconData icon,
  ) {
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
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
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
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    textBaseline: TextBaseline.alphabetic,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        unit,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
