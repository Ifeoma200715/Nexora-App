import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/meet_launcher.dart';
import '../services/nexora_store.dart';
import '../theme/nexora_theme.dart';
import 'common_widgets.dart';

/// Opens a modal sheet to schedule a meeting with date, time, reminder, and Google Meet link.
Future<ClassMeeting?> showScheduleMeetingSheet(
  BuildContext context,
  NexoraStore store, {
  StudyGroup? initialGroup,
}) {
  return showModalBottomSheet<ClassMeeting>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NexoraColors.navySurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _ScheduleMeetingSheet(
      store: store,
      initialGroup: initialGroup,
    ),
  );
}

class _ScheduleMeetingSheet extends StatefulWidget {
  const _ScheduleMeetingSheet({
    required this.store,
    this.initialGroup,
  });

  final NexoraStore store;
  final StudyGroup? initialGroup;

  @override
  State<_ScheduleMeetingSheet> createState() => _ScheduleMeetingSheetState();
}

class _ScheduleMeetingSheetState extends State<_ScheduleMeetingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _meetLinkController = TextEditingController();

  late StudyGroup? _selectedGroup;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  int _durationMinutes = 60;
  int _reminderMinutes = 15;
  bool _reminderEnabled = true;

  @override
  void initState() {
    super.initState();
    final groups = widget.store.groups;
    _selectedGroup =
        widget.initialGroup ?? (groups.isNotEmpty ? groups.first : null);
    if (_selectedGroup?.defaultMeetLink != null) {
      _meetLinkController.text = _selectedGroup!.defaultMeetLink!;
    }
    final defaultStart = DateTime.now().add(const Duration(hours: 1));
    _selectedDate =
        DateTime(defaultStart.year, defaultStart.month, defaultStart.day);
    _selectedTime =
        TimeOfDay(hour: defaultStart.hour, minute: defaultStart.minute);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _meetLinkController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate() || _selectedGroup == null) return;
    final scheduledAt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    final rawLink = _meetLinkController.text.trim();
    final parsed = MeetLauncher.parseMeetUri(rawLink);
    final meeting = widget.store.scheduleMeeting(
      title: _titleController.text,
      group: _selectedGroup!,
      scheduledAt: scheduledAt,
      durationMinutes: _durationMinutes,
      meetLink: parsed?.toString() ?? (rawLink.isEmpty ? null : rawLink),
      reminderMinutesBefore: _reminderEnabled ? _reminderMinutes : 0,
      reminderEnabled: _reminderEnabled && _reminderMinutes > 0,
    );
    Navigator.of(context).pop(meeting);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final groups = widget.store.groups;
    final combinedDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Schedule Class / Meeting',
                    style: TextStyle(
                      color: NexoraColors.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (groups.isEmpty)
                const Text(
                  'Create a group first before scheduling a meeting.',
                  style: TextStyle(color: NexoraColors.warningAmber),
                )
              else ...[
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Session Title',
                    hintText: 'e.g. Week 7 Lecture — Consensus Algorithms',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a meeting title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedGroup?.id,
                  dropdownColor: NexoraColors.navySurfaceElevated,
                  decoration: const InputDecoration(
                    labelText: 'Study Group / Course',
                  ),
                  items: groups
                      .map(
                        (g) => DropdownMenuItem(
                          value: g.id,
                          child: Text('${g.courseCode} • ${g.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    final found =
                        groups.where((g) => g.id == id).firstOrNull;
                    setState(() {
                      _selectedGroup = found;
                      if (_meetLinkController.text.trim().isEmpty &&
                          found?.defaultMeetLink != null) {
                        _meetLinkController.text = found!.defaultMeetLink!;
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_month, size: 18),
                        label: Text(
                          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.access_time, size: 18),
                        label: Text(_selectedTime.format(context)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Starts: ${formatMeetingDateTime(combinedDateTime)}',
                  style: const TextStyle(
                    color: NexoraColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Duration',
                  style: TextStyle(
                    color: NexoraColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [30, 45, 60, 90].map((mins) {
                    return ChoiceChip(
                      label: Text('$mins min'),
                      selected: _durationMinutes == mins,
                      onSelected: (_) =>
                          setState(() => _durationMinutes = mins),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Meeting Reminder',
                    style: TextStyle(
                      color: NexoraColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    _reminderEnabled
                        ? 'Highlight reminder $_reminderMinutes min before class'
                        : 'No reminder set',
                    style: const TextStyle(
                      color: NexoraColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: _reminderEnabled,
                  onChanged: (v) => setState(() => _reminderEnabled = v),
                ),
                if (_reminderEnabled)
                  Wrap(
                    spacing: 8,
                    children: [5, 15, 30, 60].map((mins) {
                      return ChoiceChip(
                        label: Text('$mins min before'),
                        selected: _reminderMinutes == mins,
                        onSelected: (_) =>
                            setState(() => _reminderMinutes = mins),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _meetLinkController,
                  decoration: const InputDecoration(
                    labelText: 'Google Meet Link (optional)',
                    hintText: 'https://meet.google.com/abc-defg-hij',
                    prefixIcon: Icon(Icons.video_camera_front_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    if (MeetLauncher.parseMeetUri(value) == null) {
                      return 'Enter a valid Meet link (https://meet.google.com/...)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.event_available_outlined),
                    label: const Text('Save Scheduled Meeting'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
