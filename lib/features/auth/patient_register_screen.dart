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

class PatientRegisterScreen extends ConsumerStatefulWidget {
  const PatientRegisterScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<PatientRegisterScreen> createState() => _PatientRegisterScreenState();
}

class _PatientRegisterScreenState extends ConsumerState<PatientRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _codeController = TextEditingController();
  final _dobController = TextEditingController();
  final _nationalIdController = TextEditingController();
  final _historyController = TextEditingController();
  
  final _insProviderController = TextEditingController();
  final _insPolicyController = TextEditingController();
  final _insExpiryController = TextEditingController();
  
  final _emergNameController = TextEditingController();
  final _emergPhoneController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedGender;
  String? _selectedBloodType;
  String? _selectedDoctorId;

  final List<String> _allergies = [];
  final List<String> _chronicConditions = [];

  final List<String> _availableAllergies = ['Penicillin', 'Peanuts', 'Latex', 'Pollen', 'Shellfish'];
  final List<String> _availableConditions = ['Hypertension', 'Diabetes', 'Asthma', 'Heart Disease', 'Thyroid'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(doctorProvider.notifier).fetchDoctors());
  }

  @override
  void dispose() {
    _codeController.dispose();
    _dobController.dispose();
    _nationalIdController.dispose();
    _historyController.dispose();
    _insProviderController.dispose();
    _insPolicyController.dispose();
    _insExpiryController.dispose();
    _emergNameController.dispose();
    _emergPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _selectDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _toggleAllergy(String allergy, bool selected) {
    setState(() {
      if (selected) {
        _allergies.add(allergy);
      } else {
        _allergies.remove(allergy);
      }
    });
  }

  void _toggleCondition(String condition, bool selected) {
    setState(() {
      if (selected) {
        _chronicConditions.add(condition);
      } else {
        _chronicConditions.remove(condition);
      }
    });
  }

  void _onSubmit() async {
    if (_formKey.currentState!.validate()) {
      final payload = {
        'patientCode': _codeController.text.trim(),
        'dateOfBirth': _dobController.text.trim(),
        'gender': _selectedGender,
        'bloodType': _selectedBloodType,
        'nationalId': _nationalIdController.text.trim(),
        'medicalHistory': _historyController.text.trim(),
        'allergies': _allergies,
        'chronicConditions': _chronicConditions,
        'insuranceProvider': _insProviderController.text.trim(),
        'insurancePolicyNo': _insPolicyController.text.trim(),
        'insuranceExpiry': _insExpiryController.text.trim(),
        'emergencyContactName': _emergNameController.text.trim(),
        'emergencyContactPhone': _emergPhoneController.text.trim(),
        'doctorId': _selectedDoctorId,
        'notes': _notesController.text.trim(),
      };

      final success = await ref.read(patientProvider.notifier).registerPatient(payload);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Patient registered successfully!')),
        );
        context.go('/layout/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final patientState = ref.watch(patientProvider);
    final doctorState = ref.watch(doctorProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Patient Registration')),
      body: doctorState.isLoading
          ? const LoadingWidget(message: 'Loading Doctors Directory...')
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Complete Patient Profile',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    CustomTextField(
                      controller: _codeController,
                      labelText: 'Patient Code',
                      placeholder: 'e.g. PAT-90210',
                      prefixIcon: Icons.qr_code_rounded,
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _dobController,
                      labelText: 'Date of Birth',
                      placeholder: 'YYYY-MM-DD',
                      prefixIcon: Icons.calendar_today_rounded,
                      readOnly: true,
                      onTap: () => _selectDate(_dobController),
                    ),
                    const SizedBox(height: 16),
                    
                    // Gender Dropdown
                    const Text(
                      'Gender',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedGender,
                      decoration: const InputDecoration(hintText: 'Select Gender'),
                      items: ['MALE', 'FEMALE', 'OTHER'].map((g) {
                        return DropdownMenuItem(value: g, child: Text(g));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedGender = val),
                    ),
                    const SizedBox(height: 16),
                    
                    // Blood Type Dropdown
                    const Text(
                      'Blood Type',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedBloodType,
                      decoration: const InputDecoration(hintText: 'Select Blood Type'),
                      items: ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'].map((b) {
                        return DropdownMenuItem(value: b, child: Text(b));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedBloodType = val),
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _nationalIdController,
                      labelText: 'National ID',
                      placeholder: 'Enter Identification Number',
                      prefixIcon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 24),
                    
                    // Allergies List
                    const Text('Allergies', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 8),
                    ..._availableAllergies.map((allergy) {
                      return CheckboxListTile(
                        title: Text(allergy),
                        value: _allergies.contains(allergy),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (val) => _toggleAllergy(allergy, val ?? false),
                      );
                    }).toList(),
                    const SizedBox(height: 16),
                    
                    // Chronic Conditions
                    const Text('Chronic Conditions', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 8),
                    ..._availableConditions.map((cond) {
                      return CheckboxListTile(
                        title: Text(cond),
                        value: _chronicConditions.contains(cond),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        onChanged: (val) => _toggleCondition(cond, val ?? false),
                      );
                    }).toList(),
                    const SizedBox(height: 24),
                    
                    // Insurance Details
                    const Text('Insurance Details', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _insProviderController,
                      labelText: 'Insurance Provider',
                      placeholder: 'Blue Cross / Aetna',
                      prefixIcon: Icons.security_rounded,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _insPolicyController,
                      labelText: 'Policy Number',
                      placeholder: 'POL-12345678',
                      prefixIcon: Icons.numbers_rounded,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _insExpiryController,
                      labelText: 'Insurance Expiry Date',
                      placeholder: 'YYYY-MM-DD',
                      prefixIcon: Icons.date_range_rounded,
                      readOnly: true,
                      onTap: () => _selectDate(_insExpiryController),
                    ),
                    const SizedBox(height: 24),
                    
                    // Emergency Contact
                    const Text('Emergency Contact', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _emergNameController,
                      labelText: 'Contact Name',
                      placeholder: 'Jane Doe',
                      prefixIcon: Icons.contact_phone_outlined,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _emergPhoneController,
                      labelText: 'Contact Phone',
                      placeholder: '+1-555-0199',
                      prefixIcon: Icons.phone_android_rounded,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 24),
                    
                    // Assign Doctor
                    const Text(
                      'Primary Care Physician *',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedDoctorId,
                      decoration: const InputDecoration(hintText: 'Select Doctor'),
                      validator: (value) => value == null ? 'Please select a doctor' : null,
                      items: doctorState.doctors.map((doc) {
                        return DropdownMenuItem(value: doc.id, child: Text('Dr. ${doc.name}'));
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedDoctorId = val),
                    ),
                    const SizedBox(height: 20),
                    
                    CustomTextField(
                      controller: _historyController,
                      labelText: 'General Medical History',
                      placeholder: 'Previous surgeries, major illnesses...',
                      prefixIcon: Icons.history_edu_rounded,
                    ),
                    const SizedBox(height: 16),
                    
                    CustomTextField(
                      controller: _notesController,
                      labelText: 'Additional Notes',
                      placeholder: 'Doctor notes, dietary restrictions...',
                      prefixIcon: Icons.note_add_outlined,
                    ),
                    const SizedBox(height: 32),
                    
                    if (patientState.errorMessage != null) ...[
                      Text(
                        patientState.errorMessage!,
                        style: const TextStyle(color: AppColors.error, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                    ],
                    
                    CustomButton(
                      text: 'Submit Patient Profile',
                      isLoading: patientState.isLoading,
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
