import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:medconsult_mobile/core/untils/image_untils.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/loading_widget.dart';
import '../../providers/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _langController;

  File? _selectedImage;
  bool _photoLoadFailed = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _langController = TextEditingController(text: user?.language ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _langController.dispose();
    super.dispose();
  }

  void _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  void _onSave() async {
    if (_formKey.currentState!.validate()) {
      final user = ref.read(authProvider).user;
      if (user == null) return;

      await ref
          .read(authProvider.notifier)
          .updateProfile(
            id: user.id,
            fullName: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            language: _langController.text.trim(),
            filePath: _selectedImage?.path,
          );

      if (mounted && ref.read(authProvider).errorMessage == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    if (user == null) {
      return const Scaffold(
        body: LoadingWidget(message: 'Syncing User Account...'),
      );
    }

    final hasCompletedPatient =
        user.patientId != null && user.patientId!.isNotEmpty;
    final hasCompletedDoctor =
        user.doctorId != null && user.doctorId!.isNotEmpty;

    return Scaffold(
      body: Column(
        children: [
          // Header (replaces the old AppBar) — this screen stays inside
          // the ShellRoute for bottom-nav; MedConsult AppBar already
          // shows above from LayoutWrapper.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'My Profile',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.error,
                  ),
                  onPressed: () async {
                    await ref.read(authProvider.notifier).logout();
                    if (mounted) context.go('/login');
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Photo Picker Card
                    Center(
                      child: GestureDetector(
                        onTap: _pickImage,
                        child: Stack(
                          children: [
                            Builder(
                              builder: (context) {
                                final photoUrl = resolveProfilePhotoUrl(
                                  user.profilePhoto,
                                );
                                final showNetworkPhoto =
                                    _selectedImage == null &&
                                    photoUrl != null &&
                                    !_photoLoadFailed;
                                return CircleAvatar(
                                  radius: 56,
                                  backgroundColor: AppColors.primary
                                      .withOpacity(0.1),
                                  backgroundImage: _selectedImage != null
                                      ? FileImage(_selectedImage!)
                                            as ImageProvider
                                      : (showNetworkPhoto
                                            ? NetworkImage(photoUrl)
                                            : null),
                                  onBackgroundImageError: showNetworkPhoto
                                      ? (exception, stackTrace) {
                                          if (mounted)
                                            setState(
                                              () => _photoLoadFailed = true,
                                            );
                                        }
                                      : null,
                                  child:
                                      _selectedImage == null &&
                                          !showNetworkPhoto
                                      ? Text(
                                          user.fullName.trim().isEmpty
                                              ? 'U'
                                              : user.fullName
                                                    .trim()
                                                    .split(RegExp(r'\s+'))
                                                    .where((e) => e.isNotEmpty)
                                                    .map((e) => e[0])
                                                    .take(1)
                                                    .join()
                                                    .toUpperCase(),
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 32,
                                          ),
                                        )
                                      : null,
                                );
                              },
                            ),
                            Positioned(
                              bottom: 0,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    CustomTextField(
                      controller: _nameController,
                      labelText: 'Full Name *',
                      placeholder: 'e.g. John Doe',
                      prefixIcon: Icons.person_outline_rounded,
                      validator: (v) => v == null || v.isEmpty
                          ? 'Full name is required'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: TextEditingController(text: user.email),
                      labelText: 'Email Address',
                      readOnly: true,
                      prefixIcon: Icons.mail_outline_rounded,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _phoneController,
                      labelText: 'Phone Number',
                      placeholder: '+1-555-0199',
                      prefixIcon: Icons.phone_android_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      controller: _langController,
                      labelText: 'Preferred Language',
                      placeholder: 'English',
                      prefixIcon: Icons.translate_rounded,
                    ),
                    const SizedBox(height: 24),

                    _buildDetailRow('Account Role', user.role),
                    if (user.patientId != null)
                      _buildDetailRow('Patient ID Key', user.patientId!),
                    if (user.doctorId != null)
                      _buildDetailRow('Doctor ID Key', user.doctorId!),

                    const SizedBox(height: 24),

                    // Complete Profile Prompt links
                    if (!hasCompletedPatient && !hasCompletedDoctor) ...[
                      const Divider(color: AppColors.border),
                      const SizedBox(height: 12),
                      const Text(
                        'Finish profile setup to access portal:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  context.push('/patient-register'),
                              child: const Text('As Patient'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => context.push('/dr-register'),
                              child: const Text('As Doctor'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],

                    if (authState.errorMessage != null) ...[
                      Text(
                        authState.errorMessage!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                    ],

                    CustomButton(
                      text: 'Save Profile Changes',
                      isLoading: authState.isLoading,
                      onPressed: _onSave,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
