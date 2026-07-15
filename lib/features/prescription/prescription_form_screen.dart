import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/custom_button.dart';
import '../../providers/health_provider.dart';

class PrescriptionFormScreen extends ConsumerStatefulWidget {
  final String consultationId;
  const PrescriptionFormScreen({Key? key, required this.consultationId}) : super(key: key);

  @override
  ConsumerState<PrescriptionFormScreen> createState() => _PrescriptionFormScreenState();
}

class _PrescriptionFormScreenState extends ConsumerState<PrescriptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Dynamic list of medicine items: each row is represented by a set of text controllers
  final List<Map<String, TextEditingController>> _medicines = [];

  @override
  void initState() {
    super.initState();
    _addMedicineRow();
  }

  @override
  void dispose() {
    for (var row in _medicines) {
      row.values.forEach((c) => c.dispose());
    }
    super.dispose();
  }

  void _addMedicineRow() {
    setState(() {
      _medicines.add({
        'medicationName': TextEditingController(),
        'dosage': TextEditingController(),
        'frequency': TextEditingController(),
        'durationDays': TextEditingController(),
        'refillsAllowed': TextEditingController(text: '0'),
        'instructions': TextEditingController(),
      });
    });
  }

  void _removeMedicineRow(int index) {
    if (_medicines.length > 1) {
      setState(() {
        final row = _medicines.removeAt(index);
        row.values.forEach((c) => c.dispose());
      });
    }
  }

  void _onSubmit() async {
    if (_formKey.currentState!.validate()) {
      final itemsPayload = _medicines.map((med) {
        return {
          'medicationName': med['medicationName']!.text.trim(),
          'dosage': med['dosage']!.text.trim(),
          'frequency': med['frequency']!.text.trim(),
          'durationDays': med['durationDays']!.text.trim(),
          'refillsAllowed': int.tryParse(med['refillsAllowed']!.text.trim()) ?? 0,
          'instructions': med['instructions']!.text.trim(),
        };
      }).toList();

      final success = await ref.read(healthProvider.notifier).registerPrescription(itemsPayload, widget.consultationId);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Prescription registered successfully!')),
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final healthState = ref.watch(healthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Prescription'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Prescribed Medications', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: _addMedicineRow,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Medication'),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              ...List.generate(_medicines.length, (index) {
                final row = _medicines[index];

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
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Medication #${index + 1}',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                            ),
                            if (_medicines.length > 1)
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                                onPressed: () => _removeMedicineRow(index),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        CustomTextField(
                          controller: row['medicationName']!,
                          labelText: 'Medication Name *',
                          placeholder: 'Amoxicillin 500mg',
                          validator: (v) => v == null || v.isEmpty ? 'Medication name required' : null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                controller: row['dosage']!,
                                labelText: 'Dosage *',
                                placeholder: '1 tablet',
                                validator: (v) => v == null || v.isEmpty ? 'Dosage required' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: CustomTextField(
                                controller: row['frequency']!,
                                labelText: 'Frequency *',
                                placeholder: 'Three times daily',
                                validator: (v) => v == null || v.isEmpty ? 'Frequency required' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: CustomTextField(
                                controller: row['durationDays']!,
                                labelText: 'Duration (days)',
                                placeholder: '7 days',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: CustomTextField(
                                controller: row['refillsAllowed']!,
                                labelText: 'Refills Allowed',
                                placeholder: '0',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          controller: row['instructions']!,
                          labelText: 'Instructions',
                          placeholder: 'Take after meals with plenty of water',
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),

              const SizedBox(height: 24),
              if (healthState.errorMessage != null) ...[
                Text(
                  healthState.errorMessage!,
                  style: const TextStyle(color: AppColors.error, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
              ],

              CustomButton(
                text: 'Save and Emit Prescription',
                isLoading: healthState.isLoading,
                onPressed: _onSubmit,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
