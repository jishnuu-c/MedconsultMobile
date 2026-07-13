import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../providers/doctor_provider.dart';

class DoctorSchedulesScreen extends ConsumerStatefulWidget {
  const DoctorSchedulesScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DoctorSchedulesScreen> createState() => _DoctorSchedulesScreenState();
}

class _DoctorSchedulesScreenState extends ConsumerState<DoctorSchedulesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(doctorProvider.notifier).fetchOwnSchedules());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(doctorProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Weekly Schedules'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: AppColors.primary),
            onPressed: () => context.push('/layout/add-schedule'),
          )
        ],
      ),
      body: state.isLoading
          ? const LoadingWidget(message: 'Loading Schedule Logs...')
          : state.schedules.isEmpty
              ? EmptyStateWidget(
                  title: 'No Schedules Logged',
                  description: 'Add repeat consultation times for patients to schedule slots.',
                  icon: Icons.calendar_month_outlined,
                  buttonText: 'Add Slot',
                  onButtonPressed: () => context.push('/layout/add-schedule'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: state.schedules.length,
                  itemBuilder: (context, index) {
                    final schedule = state.schedules[index];
                    final day = schedule['dayOfWeek'] ?? 'N/A';
                    final start = schedule['startTime'] ?? 'N/A';
                    final end = schedule['endTime'] ?? 'N/A';
                    final type = schedule['scheduleType'] ?? 'N/A';
                    final duration = schedule['slotDuration'] ?? 30;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.schedule_rounded, color: AppColors.primary),
                        ),
                        title: Text('$day ($type)', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('$start - $end\nSlot Duration: $duration mins'),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) {
                                return AlertDialog(
                                  title: const Text('Delete Schedule Slot'),
                                  content: const Text('Are you sure you want to delete this repeating consultation slot?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                                      child: const Text('Delete'),
                                    )
                                  ],
                                );
                              },
                            );
                            if (confirm == true) {
                              final id = schedule['scheduleId']?.toString();
                              if (id != null) {
                                await ref.read(doctorProvider.notifier).removeScheduleSlot(id);
                              }
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
