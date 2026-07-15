import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/loading_widget.dart';
import '../../core/widgets/empty_state_widget.dart';
import '../../providers/auth_provider.dart';
import '../../providers/lab_provider.dart';

class LabResultsListScreen extends ConsumerStatefulWidget {
  final String patientId;
  // Whether the back arrow should be shown. Only relevant when showAppBar
  // is true.
  final bool showBackButton;
  // Whether to render this screen's own AppBar at all. Set to false when
  // embedded inside ShellRoute/LayoutWrapper (e.g. patient's landing view),
  // which already provides the global "MedConsult" AppBar — avoids a
  // duplicate/nested appbar. Defaults to true for the standalone
  // drill-down usage (doctor tapping into a specific patient's results).
  final bool showAppBar;
  const LabResultsListScreen({
    Key? key,
    required this.patientId,
    this.showBackButton = true,
    this.showAppBar = true,
  }) : super(key: key);

  @override
  ConsumerState<LabResultsListScreen> createState() =>
      _LabResultsListScreenState();
}

class _LabResultsListScreenState extends ConsumerState<LabResultsListScreen> {
  final _reviewFormKey = GlobalKey<FormState>();
  final _doctorNotesController = TextEditingController();
  String? _selectedLabStatus;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(labProvider.notifier).fetchLabResults(widget.patientId),
    );
  }

  @override
  void dispose() {
    _doctorNotesController.dispose();
    super.dispose();
  }

  String _getItemStatus(dynamic item) {
    final val = double.tryParse(item['value']?.toString() ?? '');
    final min = double.tryParse(item['referenceMin']?.toString() ?? '');
    final max = double.tryParse(item['referenceMax']?.toString() ?? '');

    if (val == null || min == null || max == null) return 'Normal';
    if (val < min) return 'Low';
    if (val > max) return 'High';
    return 'Normal';
  }

  Color _getItemStatusColor(String status) {
    switch (status) {
      case 'Low':
      case 'High':
        return AppColors.error;
      default:
        return AppColors.success;
    }
  }

  void _showResultDetailsDialog(dynamic result) async {
    // Load full details by ID first
    final id = result.labResultId;
    await ref.read(labProvider.notifier).fetchLabResultById(id);
    final fullDetails = ref.read(labProvider).selectedLabResult;

    if (fullDetails == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load lab details')),
      );
      return;
    }

    _doctorNotesController.text = fullDetails?.doctorNotes ?? '';
    // Backend's real status enum is PENDING / REVIEWED / FLAGGED (matches
    // Angular's <select>). PENDING means "not reviewed yet" and isn't a
    // selectable dropdown option, so it must map to null - not to a made-up
    // default like 'NORMAL', which doesn't exist as an item and crashes
    // DropdownButtonFormField.
    final currentStatus = fullDetails?.labStatus;
    _selectedLabStatus =
        (currentStatus == 'REVIEWED' || currentStatus == 'FLAGGED')
        ? currentStatus
        : null;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        final role = ref.read(authProvider).user?.role ?? '';
        final isDoctor = role.toUpperCase() == 'DOCTOR';

        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: Text(fullDetails!.panelName),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Test Date: ${fullDetails.testDate}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Ordered By: ${fullDetails.orderedBy}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (fullDetails.labSource != null)
                        Text(
                          'Lab Source: ${fullDetails.labSource}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      const Divider(height: 24, color: AppColors.border),

                      const Text(
                        'Test Results',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // List of items
                      ...fullDetails.labItems.map((item) {
                        final valStr = item.value;
                        final unit = item.unit;
                        final min = item.referenceMin;
                        final max = item.referenceMax;
                        final rangeStr = (min.isNotEmpty && max.isNotEmpty)
                            ? '($min - $max)'
                            : '';

                        final itemMap = {
                          'value': valStr,
                          'referenceMin': min,
                          'referenceMax': max,
                        };
                        final itemStatus = _getItemStatus(itemMap);

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.testName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    if (rangeStr.isNotEmpty)
                                      Text(
                                        'Ref Range: $rangeStr $unit',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$valStr $unit',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getItemStatusColor(
                                        itemStatus,
                                      ).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      itemStatus,
                                      style: TextStyle(
                                        color: _getItemStatusColor(itemStatus),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }).toList(),

                      const Divider(height: 24, color: AppColors.border),

                      // Review Status
                      if (fullDetails.labStatus != null) ...[
                        Row(
                          children: [
                            const Text(
                              'Review Status: ',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                fullDetails.labStatus!,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: fullDetails.labStatus == 'NORMAL'
                                      ? AppColors.success
                                      : AppColors.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (fullDetails.doctorNotes != null &&
                            fullDetails.doctorNotes!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Doctor Notes: ${fullDetails.doctorNotes!}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                        if (fullDetails.reviewedBy != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Reviewed By: ${fullDetails.reviewedBy!['name'] ?? "Physician"}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],

                      // Doctor Review Editor
                      if (isDoctor) ...[
                        const SizedBox(height: 16),
                        const Divider(color: AppColors.border),
                        const SizedBox(height: 8),
                        const Text(
                          'Doctor Actions (Add Review)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Form(
                          key: _reviewFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 10),
                              const Text(
                                'Panel Status',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              DropdownButtonFormField<String>(
                                value: _selectedLabStatus,
                                hint: const Text('-- Select --'),
                                items: ['REVIEWED', 'FLAGGED'].map((st) {
                                  return DropdownMenuItem(
                                    value: st,
                                    child: Text(st),
                                  );
                                }).toList(),
                                onChanged: (val) => setModalState(
                                  () => _selectedLabStatus = val,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Doctor Notes',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              TextFormField(
                                controller: _doctorNotesController,
                                maxLines: 2,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Enter diagnostic recommendations...',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
                if (isDoctor)
                  ElevatedButton(
                    onPressed: () async {
                      if (_reviewFormKey.currentState!.validate() &&
                          _selectedLabStatus != null) {
                        final payload = {
                          'labStatus': _selectedLabStatus!.toUpperCase(),
                          'doctorNotes': _doctorNotesController.text.trim(),
                        };
                        final ok = await ref
                            .read(labProvider.notifier)
                            .updateLabResultReview(id, payload);
                        if (ok && mounted) {
                          Navigator.pop(context);
                          // Refresh list
                          ref
                              .read(labProvider.notifier)
                              .fetchLabResults(widget.patientId);
                        }
                      }
                    },
                    child: const Text('Submit Review'),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final labState = ref.watch(labProvider);
    final userRole = ref.watch(authProvider).user?.role ?? '';
    final isDoctor = userRole.toUpperCase() == 'DOCTOR';

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: const Text('Lab Diagnostic Reports'),
              automaticallyImplyLeading: widget.showBackButton,
              actions: [
                if (!isDoctor)
                  IconButton(
                    icon: const Icon(
                      Icons.add_chart_rounded,
                      color: AppColors.primary,
                    ),
                    onPressed: () => context.push('/layout/add-lab-result'),
                  ),
              ],
            )
          : null,
      floatingActionButton: (!widget.showAppBar && !isDoctor)
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/layout/add-lab-result'),
              icon: const Icon(Icons.add_chart_rounded),
              label: const Text('Add Report'),
            )
          : null,
      body: labState.isLoading
          ? const LoadingWidget(message: 'Loading Lab Diagnostic Reports...')
          : labState.labResults.isEmpty
          ? EmptyStateWidget(
              title: 'No Diagnostic Reports',
              description:
                  'All lab results, panels, and test summaries will appear here.',
              icon: Icons.assignment_turned_in_outlined,
              buttonText: isDoctor ? null : 'Submit Report',
              onButtonPressed: isDoctor
                  ? null
                  : () => context.push('/layout/add-lab-result'),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: labState.labResults.length,
              itemBuilder: (context, index) {
                final res = labState.labResults[index];
                final reviewed =
                    res.labStatus == 'REVIEWED' || res.labStatus == 'FLAGGED';
                final displayStatus = res.labStatus ?? 'PENDING';

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    onTap: () => _showResultDetailsDialog(res),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.science_outlined,
                        color: AppColors.primary,
                      ),
                    ),
                    title: Text(
                      res.panelName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Date: ${res.testDate} • items: ${res.labItems.length}',
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: reviewed
                            ? (res.labStatus == 'REVIEWED'
                                  ? AppColors.success.withOpacity(0.1)
                                  : AppColors.error.withOpacity(0.1))
                            : Colors.grey.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        displayStatus,
                        style: TextStyle(
                          color: reviewed
                              ? (res.labStatus == 'REVIEWED'
                                    ? AppColors.success
                                    : AppColors.error)
                              : AppColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
