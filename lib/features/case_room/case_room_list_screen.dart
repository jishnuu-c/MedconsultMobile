import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../providers/case_room_provider.dart';

class CaseRoomListScreen extends ConsumerStatefulWidget {
  const CaseRoomListScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<CaseRoomListScreen> createState() => _CaseRoomListScreenState();
}

class _CaseRoomListScreenState extends ConsumerState<CaseRoomListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(caseRoomProvider.notifier).fetchCaseList());
  }

  Color _getPriorityColor(String? priority) {
    switch (priority?.toUpperCase()) {
      case 'CRITICAL': return AppColors.error;
      case 'HIGH': return AppColors.warning;
      default: return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(caseRoomProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Clinical Case Rooms')),
      body: state.isLoading
          ? const LoadingWidget(message: 'Loading Case Rooms...')
          : state.cases.isEmpty
              ? const EmptyStateWidget(
                  title: 'No Active Case Discussions',
                  description: 'Start a collaborative panel case inside any consultation chat window.',
                  icon: Icons.folder_shared_outlined,
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: state.cases.length,
                  itemBuilder: (context, index) {
                    final c = state.cases[index];
                    final title = c['title'] ?? 'Review Panel';
                    final specialty = c['specialty'] ?? 'General Medicine';
                    final description = c['description'] ?? '';
                    final priority = c['priority'] ?? 'NORMAL';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ListTile(
                        onTap: () {
                          final consultationId = c['consultationId']?.toString() ?? '0';
                          final caseId = c['caseId']?.toString() ?? c['id']?.toString() ?? '0';
                          context.push('/layout/case-discussion/$consultationId/$caseId');
                        },
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.forum_rounded, color: AppColors.primary),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getPriorityColor(priority).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                priority,
                                style: TextStyle(color: _getPriorityColor(priority), fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            )
                          ],
                        ),
                        subtitle: Text(
                          'Specialty: $specialty\n$description',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                      ),
                    );
                  },
                ),
    );
  }
}
