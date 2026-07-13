import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/loading_widget.dart';
import '../../providers/patient_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/lab_provider.dart';

class LabResultFormScreen extends ConsumerStatefulWidget {
  const LabResultFormScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<LabResultFormScreen> createState() =>
      _LabResultFormScreenState();
}

class _LabResultFormScreenState extends ConsumerState<LabResultFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _panelNameController = TextEditingController();
  final _testDateController = TextEditingController();
  final _labSourceController = TextEditingController();

  String? _selectedPatientName;
  String? _selectedDoctorName;

  // Dynamic rows: each row is represented by a set of text controllers
  final List<Map<String, TextEditingController>> _labItems = [];

  @override
  void initState() {
    super.initState();
    _testDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // Fetch patients and doctors
    Future.microtask(() {
      ref.read(patientProvider.notifier).fetchPatients();
      ref.read(doctorProvider.notifier).fetchDoctors();
    });

    // Add first row by default
    _addRow();
  }

  @override
  void dispose() {
    _panelNameController.dispose();
    _testDateController.dispose();
    _labSourceController.dispose();
    for (var controllers in _labItems) {
      controllers.values.forEach((c) => c.dispose());
    }
    super.dispose();
  }

  void _addRow() {
    setState(() {
      _labItems.add({
        'testName': TextEditingController(),
        'value': TextEditingController(),
        'unit': TextEditingController(text: 'mg/dL'),
        'referenceMin': TextEditingController(),
        'referenceMax': TextEditingController(),
      });
    });
  }

  void _removeRow(int index) {
    if (_labItems.length > 1) {
      setState(() {
        final controllers = _labItems.removeAt(index);
        controllers.values.forEach((c) => c.dispose());
      });
    }
  }

  String? _getItemRangeStatus(Map<String, TextEditingController> item) {
    final val = double.tryParse(item['value']!.text);
    final min = double.tryParse(item['referenceMin']!.text);
    final max = double.tryParse(item['referenceMax']!.text);

    if (val == null || min == null || max == null) return null;
    if (val < min) return 'Low';
    if (val > max) return 'High';
    return 'Normal';
  }

  void _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _testDateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _onSubmit() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedPatientName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a patient')),
        );
        return;
      }
      if (_selectedDoctorName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select an ordering doctor')),
        );
        return;
      }

      final itemsPayload = _labItems.map((item) {
        return {
          'testName': item['testName']!.text.trim(),
          'value': item['value']!.text.trim(),
          'unit': item['unit']!.text.trim(),
          'referenceMin': item['referenceMin']!.text.trim(),
          'referenceMax': item['referenceMax']!.text.trim(),
        };
      }).toList();

      final payload = {
        'patient': _selectedPatientName,
        'orderedBy': _selectedDoctorName,
        'panelName': _panelNameController.text.trim(),
        'testDate': _testDateController.text.trim(),
        'labSource': _labSourceController.text.trim(),
        'labItems': itemsPayload,
      };

      final success = await ref
          .read(labProvider.notifier)
          .registerLabResult(payload);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lab result submitted successfully!')),
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final patientState = ref.watch(patientProvider);
    final doctorState = ref.watch(doctorProvider);
    final labState = ref.watch(labProvider);

    final isLoading = patientState.isLoading || doctorState.isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Lab Result')),
      body: isLoading
          ? const LoadingWidget(
              message: 'Syncing doctors and patients panels...',
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Patient Selection
                    const Text(
                      'Patient Name *',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: _selectedPatientName,
                      decoration: const InputDecoration(
                        hintText: 'Select Patient',
                      ),
                      items: patientState.patients.map((p) {
                        return DropdownMenuItem(
                          value: p.patientId,
                          child: Text(p.fullName),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setState(() => _selectedPatientName = val),
                      validator: (v) =>
                          v == null ? 'Patient is required' : null,
                    ),
                    const SizedBox(height: 16),

                    // Doctor Selection
                    const Text(
                      'Ordered By (Doctor) *',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: _selectedDoctorName,
                      decoration: const InputDecoration(
                        hintText: 'Select Ordering Doctor',
                      ),
                      items: doctorState.doctors.map((d) {
                        return DropdownMenuItem(
                          value: d.id,
                          child: Text('Dr. ${d.name}'),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setState(() => _selectedDoctorName = val),
                      validator: (v) =>
                          v == null ? 'Ordering doctor is required' : null,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _panelNameController,
                      labelText: 'Panel Name *',
                      placeholder: 'Complete Blood Count (CBC)',
                      prefixIcon: Icons.folder_open_rounded,
                      validator: (v) => v == null || v.isEmpty
                          ? 'Panel name is required'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _testDateController,
                      labelText: 'Test Date *',
                      placeholder: 'YYYY-MM-DD',
                      prefixIcon: Icons.calendar_today_rounded,
                      readOnly: true,
                      onTap: _selectDate,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _labSourceController,
                      labelText: 'Lab Source',
                      placeholder: 'City Labs Inc.',
                      prefixIcon: Icons.business_outlined,
                    ),
                    const SizedBox(height: 28),

                    // Lab Items Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Test Parameter Items',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _addRow,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add Parameter'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    ...List.generate(_labItems.length, (index) {
                      final controllers = _labItems[index];
                      final status = _getItemRangeStatus(controllers);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Parameter #${index + 1}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (status != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: status == 'Normal'
                                            ? AppColors.success.withOpacity(0.1)
                                            : AppColors.error.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color: status == 'Normal'
                                              ? AppColors.success
                                              : AppColors.error,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  if (_labItems.length > 1)
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.error,
                                        size: 20,
                                      ),
                                      onPressed: () => _removeRow(index),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              CustomTextField(
                                controller: controllers['testName']!,
                                labelText: 'Test Parameter Name *',
                                placeholder: 'e.g. Hemoglobin',
                                validator: (v) => v == null || v.isEmpty
                                    ? 'Test name required'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: CustomTextField(
                                      controller: controllers['value']!,
                                      labelText: 'Value *',
                                      placeholder: '14.2',
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      onChanged: (_) => setState(() {}),
                                      validator: (v) => v == null || v.isEmpty
                                          ? 'Value required'
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: CustomTextField(
                                      controller: controllers['unit']!,
                                      labelText: 'Unit *',
                                      placeholder: 'g/dL',
                                      validator: (v) => v == null || v.isEmpty
                                          ? 'Unit required'
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: CustomTextField(
                                      controller: controllers['referenceMin']!,
                                      labelText: 'Ref Min',
                                      placeholder: '12.0',
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: CustomTextField(
                                      controller: controllers['referenceMax']!,
                                      labelText: 'Ref Max',
                                      placeholder: '16.0',
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),

                    const SizedBox(height: 24),
                    if (labState.errorMessage != null) ...[
                      Text(
                        labState.errorMessage!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                    ],

                    CustomButton(
                      text: 'Submit Diagnostic Panel',
                      isLoading: labState.isLoading,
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
