import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../providers/doctor_provider.dart';

class BookingScheduleScreen extends ConsumerStatefulWidget {
  final String doctorId;
  const BookingScheduleScreen({Key? key, required this.doctorId})
    : super(key: key);

  @override
  ConsumerState<BookingScheduleScreen> createState() =>
      _BookingScheduleScreenState();
}

class _BookingScheduleScreenState extends ConsumerState<BookingScheduleScreen> {
  final _bookingFormKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String? _selectedLocation;
  String? _selectedType;

  final List<String> _locations = ['IN_PERSON', 'VIRTUAL', 'CLINIC'];
  final List<String> _types = ['Follow-up', 'New Consult', 'Referral'];

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final docNotifier = ref.read(doctorProvider.notifier);
      await docNotifier.fetchSchedulesForDoctor(widget.doctorId);
      docNotifier.filterSchedules(_selectedDate);
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _onDateChanged(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
    ref.read(doctorProvider.notifier).filterSchedules(date);
  }

  void _showBookingDialog(dynamic slot) {
    _selectedLocation = 'VIRTUAL';
    _selectedType = 'New Consult';
    _notesController.clear();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Book Appointment Slot'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Form(
                    key: _bookingFormKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Time: ${slot['startTime']} - ${slot['endTime']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Consultation Mode *',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        DropdownButtonFormField<String>(
                          value: _selectedLocation,
                          items: _locations
                              .map(
                                (loc) => DropdownMenuItem(
                                  value: loc,
                                  child: Text(loc),
                                ),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setModalState(() => _selectedLocation = val),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Appointment Type *',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        DropdownButtonFormField<String>(
                          value: _selectedType,
                          items: _types
                              .map(
                                (t) =>
                                    DropdownMenuItem(value: t, child: Text(t)),
                              )
                              .toList(),
                          onChanged: (val) =>
                              setModalState(() => _selectedType = val),
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          controller: _notesController,
                          labelText: 'Symptoms / Appointment Notes *',
                          placeholder: 'Briefly explain reason for visit...',
                          validator: (v) => v == null || v.isEmpty
                              ? 'Notes are required'
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (_bookingFormKey.currentState!.validate() &&
                        _selectedLocation != null &&
                        _selectedType != null) {
                      final formattedDate = DateFormat(
                        'yyyy-MM-dd',
                      ).format(_selectedDate);
                      final scheduledAt =
                          '${formattedDate}T${slot['startTime']}';

                      final payload = {
                        'location': _selectedLocation,
                        'appointmentType': _selectedType,
                        'scheduledAt': scheduledAt,
                        'scheduleId': slot['scheduleId'],
                        'notes': _notesController.text.trim(),
                      };

                      final ok = await ref
                          .read(doctorProvider.notifier)
                          .bookAppointment(widget.doctorId, payload);
                      if (ok && mounted) {
                        Navigator.pop(context);
                        _showSuccessDialog();
                      }
                    }
                  },
                  child: const Text('Confirm Booking'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Booking Confirmed!'),
          content: const Text(
            'Your consultation has been booked successfully. You can view it under Appointments.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                context.go('/layout/home');
              },
              child: const Text('Go to Home'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(doctorProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: state.isLoading
          ? const LoadingWidget(message: 'Retrieving Doctor Slots...')
          : Column(
              children: [
                // Horizontal Calendar Row
                Container(
                  height: 100,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  color: AppColors.surface,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: 14, // show next 2 weeks
                    itemBuilder: (context, index) {
                      final date = DateTime.now().add(Duration(days: index));
                      final dayName = DateFormat(
                        'E',
                      ).format(date).toUpperCase();
                      final isSelected =
                          date.year == _selectedDate.year &&
                          date.month == _selectedDate.month &&
                          date.day == _selectedDate.day;

                      return GestureDetector(
                        onTap: () => _onDateChanged(date),
                        child: Container(
                          width: 60,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dayName,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${date.day}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                Expanded(
                  child: state.filteredSchedules.isEmpty
                      ? const EmptyStateWidget(
                          title: 'No Slots Available',
                          description:
                              'There are no active consultation hours logged for this date.',
                          icon: Icons.calendar_today_rounded,
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(24),
                          itemCount: state.filteredSchedules.length,
                          itemBuilder: (context, index) {
                            final slot = state.filteredSchedules[index];
                            final start = slot['startTime'] ?? 'N/A';
                            final end = slot['endTime'] ?? 'N/A';
                            final type = slot['scheduleType'] ?? 'N/A';
                            final isBooked = slot['booked'] == true;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                leading: Icon(
                                  Icons.access_time_rounded,
                                  color: isBooked
                                      ? AppColors.textSecondary
                                      : AppColors.primary,
                                ),
                                title: Text(
                                  '$start - $end',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  'Type: $type • Slot Duration: ${slot['slotDuration']} mins',
                                ),
                                trailing: ElevatedButton(
                                  onPressed: isBooked
                                      ? null
                                      : () => _showBookingDialog(slot),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(80, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    backgroundColor: isBooked
                                        ? AppColors.border
                                        : null,
                                    foregroundColor: isBooked
                                        ? AppColors.textSecondary
                                        : null,
                                  ),
                                  child: Text(isBooked ? 'Booked' : 'Book'),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
