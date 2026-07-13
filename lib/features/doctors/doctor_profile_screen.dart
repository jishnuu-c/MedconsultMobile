import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:medconsult_mobile/core/untils/image_untils.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../providers/doctor_provider.dart';

class DoctorProfileScreen extends ConsumerStatefulWidget {
  final String doctorId;
  const DoctorProfileScreen({Key? key, required this.doctorId})
    : super(key: key);

  @override
  ConsumerState<DoctorProfileScreen> createState() =>
      _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends ConsumerState<DoctorProfileScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(doctorProvider.notifier).getDoctorById(widget.doctorId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(doctorProvider);

    if (state.isLoading || state.selectedDoctor == null) {
      return const Scaffold(
        body: LoadingWidget(message: 'Loading Doctor Profile...'),
      );
    }

    final doc = state.selectedDoctor!;
    final photoUrl = resolveProfilePhotoUrl(doc.profilePhotoUrl) ?? '';
    final spec = doc.specialization ?? 'General Physician';
    final bio = doc.bio ?? 'No bio provided.';
    final hospital = doc.hospitalAffiliation ?? 'N/A';
    final experience = doc.yearsExperience ?? 0;
    final fee = doc.consultationFee ?? 0.0;
    final languages = doc.languagesSpoken.isNotEmpty
        ? doc.languagesSpoken.join(', ')
        : 'English';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar Header
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: AppColors.primary.withOpacity(0.1),
                    backgroundImage: photoUrl.isNotEmpty
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl.isEmpty
                        ? Text(
                            doc.name.trim().isEmpty
                                ? 'D'
                                : doc.name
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
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Dr. ${doc.name}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      spec,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Bio Section
            const Text(
              'Professional Bio',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              bio,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),

            // Details Section
            const Text(
              'Practice Details',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              'Hospital Affiliation',
              hospital,
              Icons.business_outlined,
            ),
            _buildInfoRow(
              'Years Experience',
              '$experience Years',
              Icons.history_rounded,
            ),
            _buildInfoRow(
              'Consultation Fee',
              '\$${fee.toStringAsFixed(2)}',
              Icons.attach_money_rounded,
            ),
            _buildInfoRow(
              'Languages Spoken',
              languages,
              Icons.translate_rounded,
            ),
            if (doc.subSpecialities.isNotEmpty)
              _buildInfoRow(
                'Sub-specialities',
                doc.subSpecialities.join(', '),
                Icons.star_border_rounded,
              ),
            const SizedBox(height: 40),

            // Actions Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => context.push('/layout/chat/${doc.id}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      foregroundColor: AppColors.primary,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.chat_bubble_outline_rounded),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Send Message',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => context.push('/layout/schedule/${doc.id}'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.calendar_month_rounded),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Book Slot',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
