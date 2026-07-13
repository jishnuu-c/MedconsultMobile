import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/custom_button.dart';
import '../../providers/doctor_provider.dart';

class DoctorRegisterScreen extends ConsumerStatefulWidget {
  const DoctorRegisterScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DoctorRegisterScreen> createState() => _DoctorRegisterScreenState();
}

class _DoctorRegisterScreenState extends ConsumerState<DoctorRegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _codeController = TextEditingController();
  final _licenseNoController = TextEditingController();
  final _licenseAuthorityController = TextEditingController();
  final _experienceController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _feeController = TextEditingController();
  final _bioController = TextEditingController();

  String? _selectedSpeciality;
  final List<String> _selectedSubSpecialities = [];
  final List<String> _selectedLanguages = [];

  final Map<String, List<String>> _specialityMap = {
    'Cardiology': ['Interventional Cardiology', 'Non-Invasive Cardiology'],
    'Dermatology': ['Cosmetic Dermatology', 'Pediatric Dermatology'],
    'Neurology': ['Stroke', 'Epilepsy', 'Neurocritical Care'],
    'Orthopedics': ['Joint Replacement', 'Spine Surgery'],
  };

  final List<String> _availableLanguages = [
    'English', 'Hindi', 'Malayalam', 'Tamil', 'Telugu', 
    'Kannada', 'Arabic', 'French', 'German', 'Spanish', 
    'Chinese', 'Japanese'
  ];

  @override
  void dispose() {
    _codeController.dispose();
    _licenseNoController.dispose();
    _licenseAuthorityController.dispose();
    _experienceController.dispose();
    _hospitalController.dispose();
    _feeController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _onSpecialityChanged(String? val) {
    setState(() {
      _selectedSpeciality = val;
      _selectedSubSpecialities.clear();
    });
  }

  void _toggleSubSpeciality(String sub, bool select) {
    setState(() {
      if (select) {
        _selectedSubSpecialities.add(sub);
      } else {
        _selectedSubSpecialities.remove(sub);
      }
    });
  }

  void _toggleLanguage(String lang, bool select) {
    setState(() {
      if (select) {
        _selectedLanguages.add(lang);
      } else {
        _selectedLanguages.remove(lang);
      }
    });
  }

  void _onSubmit() async {
    if (_formKey.currentState!.validate()) {
      final payload = {
        'doctorCode': _codeController.text.trim(),
        'speciality': _selectedSpeciality,
        'subSpecialities': _selectedSubSpecialities,
        'licenseNumber': _licenseNoController.text.trim(),
        'licenseAuthority': _licenseAuthorityController.text.trim(),
        'yearsExperience': int.tryParse(_experienceController.text.trim()) ?? 0,
        'hospitalAffiliation': _hospitalController.text.trim(),
        'languagesSpoken': _selectedLanguages,
        'consultationFee': double.tryParse(_feeController.text.trim()) ?? 0.0,
        'bio': _bioController.text.trim(),
      };

      final success = await ref.read(doctorProvider.notifier).registerDoctor(payload);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Doctor profile registered successfully!')),
        );
        context.go('/layout/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctorState = ref.watch(doctorProvider);
    final subs = _selectedSpeciality != null ? _specialityMap[_selectedSpeciality] ?? [] : [];

    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Complete Doctor Profile',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 20),
              
              CustomTextField(
                controller: _codeController,
                labelText: 'Doctor Code *',
                placeholder: 'e.g. DOC-38102',
                prefixIcon: Icons.qr_code_rounded,
                validator: (value) => value == null || value.isEmpty ? 'Doctor code is required' : null,
              ),
              const SizedBox(height: 16),
              
              // Speciality Dropdown
              const Text('Speciality *', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedSpeciality,
                decoration: const InputDecoration(hintText: 'Select Speciality'),
                validator: (value) => value == null ? 'Speciality is required' : null,
                items: _specialityMap.keys.map((s) {
                  return DropdownMenuItem(value: s, child: Text(s));
                }).toList(),
                onChanged: _onSpecialityChanged,
              ),
              const SizedBox(height: 16),
              
              // Subspecialities Checklist
              if (subs.isNotEmpty) ...[
                const Text('Sub-specialities', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 8),
                ...subs.map((sub) {
                  return CheckboxListTile(
                    title: Text(sub),
                    value: _selectedSubSpecialities.contains(sub),
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: (val) => _toggleSubSpeciality(sub, val ?? false),
                  );
                }).toList(),
                const SizedBox(height: 16),
              ],
              
              CustomTextField(
                controller: _licenseNoController,
                labelText: 'License Number *',
                placeholder: 'Enter Medical Board License Number',
                prefixIcon: Icons.badge_outlined,
                validator: (value) => value == null || value.isEmpty ? 'License number is required' : null,
              ),
              const SizedBox(height: 16),
              
              CustomTextField(
                controller: _licenseAuthorityController,
                labelText: 'License Authority *',
                placeholder: 'State Medical Board',
                prefixIcon: Icons.gavel_rounded,
                validator: (value) => value == null || value.isEmpty ? 'License authority is required' : null,
              ),
              const SizedBox(height: 16),
              
              CustomTextField(
                controller: _experienceController,
                labelText: 'Years of Experience *',
                placeholder: '0',
                prefixIcon: Icons.timeline_rounded,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Years of experience is required';
                  }
                  final exp = int.tryParse(value);
                  if (exp == null || exp < 0) {
                    return 'Must be a non-negative number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              CustomTextField(
                controller: _hospitalController,
                labelText: 'Hospital Affiliation',
                placeholder: 'City General Hospital',
                prefixIcon: Icons.local_hospital_rounded,
              ),
              const SizedBox(height: 16),
              
              CustomTextField(
                controller: _feeController,
                labelText: 'Consultation Fee (\$) *',
                placeholder: '50',
                prefixIcon: Icons.attach_money_rounded,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value != null && value.isNotEmpty && double.tryParse(value) == null) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              
              // Languages Checklist
              const Text('Languages Spoken', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 8),
              ..._availableLanguages.map((lang) {
                return CheckboxListTile(
                  title: Text(lang),
                  value: _selectedLanguages.contains(lang),
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (val) => _toggleLanguage(lang, val ?? false),
                );
              }).toList(),
              const SizedBox(height: 24),
              
              CustomTextField(
                controller: _bioController,
                labelText: 'Professional Bio',
                placeholder: 'Tell patients about your background...',
                prefixIcon: Icons.description_outlined,
              ),
              const SizedBox(height: 32),
              
              if (doctorState.errorMessage != null) ...[
                Text(
                  doctorState.errorMessage!,
                  style: const TextStyle(color: AppColors.error, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
              ],
              
              CustomButton(
                text: 'Register Doctor Profile',
                isLoading: doctorState.isLoading,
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
