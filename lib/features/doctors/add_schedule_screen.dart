import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/custom_button.dart';
import '../../providers/doctor_provider.dart';

class AddScheduleScreen extends ConsumerStatefulWidget {
  const AddScheduleScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AddScheduleScreen> createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends ConsumerState<AddScheduleScreen> {
  final _formKey = GlobalKey<FormState>();

  final _startTimeController = TextEditingController();
  final _endTimeController = TextEditingController();
  final _fromController = TextEditingController();
  final _untilController = TextEditingController();
  final _durationController = TextEditingController(text: '30');
  final _gapController = TextEditingController(text: '0');

  String? _selectedDay;
  String? _selectedType;

  final List<String> _days = ['MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];
  final List<String> _types = ['REPEAT', 'ONE_TIME'];

  @override
  void dispose() {
    _startTimeController.dispose();
    _endTimeController.dispose();
    _fromController.dispose();
    _untilController.dispose();
    _durationController.dispose();
    _gapController.dispose();
    super.dispose();
  }

  void _selectTime(TextEditingController controller) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      final hour = picked.hour.toString().padLeft(2, '0');
      final minute = picked.minute.toString().padLeft(2, '0');
      setState(() {
        controller.text = '$hour:$minute';
      });
    }
  }

  void _selectDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _onSubmit() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedDay == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select day of week')));
        return;
      }
      if (_selectedType == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select schedule type')));
        return;
      }

      final payload = {
        'dayOfWeek': _selectedDay,
        'startTime': _startTimeController.text.trim(),
        'endTime': _endTimeController.text.trim(),
        'scheduleType': _selectedType,
        'effectiveFrom': _fromController.text.trim(),
        'effectiveUntil': _untilController.text.trim(),
        'slotDuration': int.tryParse(_durationController.text.trim()) ?? 30,
        'gapMinutes': int.tryParse(_gapController.text.trim()) ?? 0,
      };

      final success = await ref.read(doctorProvider.notifier).addScheduleSlot(payload);
      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Consultation slot added successfully!')),
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctorState = ref.watch(doctorProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Consult Slot')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Day of Week *', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedDay,
                decoration: const InputDecoration(hintText: 'Select Day'),
                items: _days.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                onChanged: (val) => setState(() => _selectedDay = val),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _startTimeController,
                      labelText: 'Start Time *',
                      placeholder: 'HH:MM',
                      prefixIcon: Icons.access_time_rounded,
                      readOnly: true,
                      onTap: () => _selectTime(_startTimeController),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _endTimeController,
                      labelText: 'End Time *',
                      placeholder: 'HH:MM',
                      prefixIcon: Icons.access_time_rounded,
                      readOnly: true,
                      onTap: () => _selectTime(_endTimeController),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const Text('Schedule Type *', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedType,
                decoration: const InputDecoration(hintText: 'Select Type'),
                items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (val) => setState(() => _selectedType = val),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _fromController,
                      labelText: 'Effective From *',
                      placeholder: 'YYYY-MM-DD',
                      prefixIcon: Icons.calendar_today_rounded,
                      readOnly: true,
                      onTap: () => _selectDate(_fromController),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _untilController,
                      labelText: 'Effective Until',
                      placeholder: 'YYYY-MM-DD',
                      prefixIcon: Icons.calendar_today_rounded,
                      readOnly: true,
                      onTap: () => _selectDate(_untilController),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _durationController,
                      labelText: 'Slot Duration (mins) *',
                      placeholder: '30',
                      keyboardType: TextInputType.number,
                      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: CustomTextField(
                      controller: _gapController,
                      labelText: 'Gap Duration (mins)',
                      placeholder: '0',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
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
                text: 'Add repeating slot',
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
