import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/custom_button.dart';
import '../../providers/vitals_provider.dart';

class VitalsRecordScreen extends ConsumerStatefulWidget {
  final String? vitalId;
  const VitalsRecordScreen({Key? key, this.vitalId}) : super(key: key);

  @override
  ConsumerState<VitalsRecordScreen> createState() => _VitalsRecordScreenState();
}

class _VitalsRecordScreenState extends ConsumerState<VitalsRecordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _hrController = TextEditingController();
  final _systolicController = TextEditingController();
  final _diastolicController = TextEditingController();
  final _spo2Controller = TextEditingController();
  final _tempController = TextEditingController();
  final _glucoseController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  double? _calculatedBmi;

  bool get _isEditMode => widget.vitalId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      Future.microtask(() async {
        await ref.read(vitalsProvider.notifier).getVitalById(widget.vitalId!);
        final selected = ref.read(vitalsProvider).selectedVital;
        if (selected != null) {
          _hrController.text = selected.heartRateBpm.toInt().toString();
          _systolicController.text = selected.bpSystolic.toInt().toString();
          _diastolicController.text = selected.bpDiastolic.toInt().toString();
          _spo2Controller.text = selected.spo2Percent.toInt().toString();
          _tempController.text = selected.temperatureC.toString();
          _glucoseController.text = selected.bloodGlucoseMmol.toString();
          _weightController.text = selected.weightKg.toString();
          _heightController.text = selected.heightCm.toString();
          _calculateBmi();
        }
      });
    }

    _weightController.addListener(_calculateBmi);
    _heightController.addListener(_calculateBmi);
  }

  @override
  void dispose() {
    _hrController.dispose();
    _systolicController.dispose();
    _diastolicController.dispose();
    _spo2Controller.dispose();
    _tempController.dispose();
    _glucoseController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  void _calculateBmi() {
    final weight = double.tryParse(_weightController.text);
    final height = double.tryParse(_heightController.text);

    if (weight != null && height != null && weight > 0 && height > 0) {
      final heightInMeters = height / 100;
      setState(() {
        _calculatedBmi = double.parse((weight / (heightInMeters * heightInMeters)).toStringAsFixed(1));
      });
    } else {
      setState(() {
        _calculatedBmi = null;
      });
    }
  }

  void _onSubmit() async {
    if (_formKey.currentState!.validate()) {
      final payload = {
        'heartRateBpm': double.tryParse(_hrController.text),
        'bpSystolic': double.tryParse(_systolicController.text),
        'bpDiastolic': double.tryParse(_diastolicController.text),
        'spo2Percent': double.tryParse(_spo2Controller.text),
        'temperatureC': double.tryParse(_tempController.text),
        'bloodGlucoseMmol': double.tryParse(_glucoseController.text),
        'weightKg': double.tryParse(_weightController.text),
        'heightCm': double.tryParse(_heightController.text),
        'bmi': _calculatedBmi,
      };

      bool success;
      if (_isEditMode) {
        success = await ref.read(vitalsProvider.notifier).editVital(payload, widget.vitalId!);
      } else {
        success = await ref.read(vitalsProvider.notifier).registerVital(payload);
      }

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isEditMode ? 'Vitals updated successfully!' : 'Vitals logged successfully!')),
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vitalsState = ref.watch(vitalsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditMode ? 'Edit Vitals' : 'Record Vitals')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: _hrController,
                labelText: 'Heart Rate (bpm)',
                placeholder: 'e.g. 72',
                prefixIcon: Icons.favorite_border_rounded,
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return null;
                  final numVal = double.tryParse(val);
                  if (numVal == null || numVal < 30 || numVal > 220) {
                    return 'Heart Rate must be between 30 and 220 bpm';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _systolicController,
                      labelText: 'BP Systolic (mmHg)',
                      placeholder: 'e.g. 120',
                      prefixIcon: Icons.arrow_upward_rounded,
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.isEmpty) return null;
                        final numVal = double.tryParse(val);
                        if (numVal == null || numVal < 60 || numVal > 250) {
                          return 'BP Systolic between 60 & 250';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _diastolicController,
                      labelText: 'BP Diastolic (mmHg)',
                      placeholder: 'e.g. 80',
                      prefixIcon: Icons.arrow_downward_rounded,
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.isEmpty) return null;
                        final numVal = double.tryParse(val);
                        if (numVal == null || numVal < 40 || numVal > 150) {
                          return 'BP Diastolic between 40 & 150';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              CustomTextField(
                controller: _spo2Controller,
                labelText: 'Blood Oxygen (SpO2 %)',
                placeholder: 'e.g. 98',
                prefixIcon: Icons.bubble_chart_outlined,
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return null;
                  final numVal = double.tryParse(val);
                  if (numVal == null || numVal < 70 || numVal > 100) {
                    return 'SpO2 must be between 70% and 100%';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              CustomTextField(
                controller: _tempController,
                labelText: 'Temperature (°C)',
                placeholder: 'e.g. 36.6',
                prefixIcon: Icons.thermostat_outlined,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (val) {
                  if (val == null || val.isEmpty) return null;
                  final numVal = double.tryParse(val);
                  if (numVal == null || numVal < 34 || numVal > 42) {
                    return 'Temperature must be between 34 and 42 °C';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              CustomTextField(
                controller: _glucoseController,
                labelText: 'Blood Glucose (mmol/L)',
                placeholder: 'e.g. 5.4',
                prefixIcon: Icons.science_outlined,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (val) {
                  if (val == null || val.isEmpty) return null;
                  final numVal = double.tryParse(val);
                  if (numVal == null || numVal < 1 || numVal > 30) {
                    return 'Glucose must be between 1 and 30 mmol/L';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _heightController,
                      labelText: 'Height (cm)',
                      placeholder: 'e.g. 175',
                      prefixIcon: Icons.height_rounded,
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.isEmpty) return null;
                        final numVal = double.tryParse(val);
                        if (numVal == null || numVal < 50 || numVal > 250) {
                          return 'Height between 50 and 250';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _weightController,
                      labelText: 'Weight (kg)',
                      placeholder: 'e.g. 70',
                      prefixIcon: Icons.monitor_weight_outlined,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (val) {
                        if (val == null || val.isEmpty) return null;
                        final numVal = double.tryParse(val);
                        if (numVal == null || numVal < 10 || numVal > 300) {
                          return 'Weight between 10 and 300';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              
              // Calculated BMI Card
              if (_calculatedBmi != null) ...[
                Card(
                  color: AppColors.primary.withOpacity(0.05),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Calculated BMI:',
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                        Text(
                          '$_calculatedBmi',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
              ],
              
              if (vitalsState.errorMessage != null) ...[
                Text(
                  vitalsState.errorMessage!,
                  style: const TextStyle(color: AppColors.error, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
              ],
              
              CustomButton(
                text: _isEditMode ? 'Update Vitals' : 'Save Vitals',
                isLoading: vitalsState.isLoading,
                onPressed: _onSubmit,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
