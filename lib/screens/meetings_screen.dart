import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/meet_launcher.dart';
import '../services/nexora_store.dart';
import '../theme/nexora_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/schedule_meeting_sheet.dart';

/// Meetings tab for scheduling classes, managing reminders, and launching Google Meet or Classroom.
class MeetingsScreen extends StatefulWidget {
  const MeetingsScreen({
    super.key,
    required this.store,
    required this.onOpenClassroom,
  });

  final NexoraStore store;
  final void Function(ClassMeeting meeting) onOpenClassroom;

  @override
  State<MeetingsScreen> createState() => _MeetingsScreenState();
}

class _MeetingsScreenState extends State<MeetingsScreen> {
  bool _upcomingOnly = true;

  Future<void> _launchMeet(String? link) async {
    final launched = await MeetLauncher.openMeetLink(link);
    if (!mounted || launched) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not open Google Meet link. Check the URL format.'),
      ),
    );
  }

  Future<void> _editMeetLink(ClassMeeting meeting) async {
    final controller = TextEditingController(text: meeting.meetLink ?? '');
    final updated = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: NexoraColors.navySurface,
          title: const Text('Attach Google Meet Link'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Google Meet URL or code',
              hintText: 'https://meet.google.com/abc-defg-hij',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pop(controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (updated == null) return;
    final parsed = MeetLauncher.parseMeetUri(updated);
    if (updated.isNotEmpty && parsed == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid Google Meet link or room code.'),
        ),
      );
      return;
    }
    widget.store.updateMeetingMeetLink(
      meeting.id,
      parsed?.toString() ?? (updated.isEmpty ? null : updated),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = _upcomingOnly
        ? widget.store.upcomingMeetings()
        : widget.store.meetings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        SectionHeader(
          title: 'Meetings & Schedule',
          subtitle: 'Dates, times, reminders, and Google Meet links',
          action: ElevatedButton.icon(
            onPressed: () => showScheduleMeetingSheet(context, widget.store),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Schedule'),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Upcoming'),
              selected: _upcomingOnly,
              onSelected: (_) => setState(() => _upcomingOnly = true),
            ),
            ChoiceChip(
              label: const Text('All Scheduled'),
              selected: !_upcomingOnly,
              onSelected: (_) => setState(() => _upcomingOnly = false),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (list.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No meetings in this view. Tap "Schedule" to create one.',
                style: TextStyle(color: NexoraColors.textSecondary),
              ),
            ),
          )
        else
          ...list.map(
            (meeting) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MeetingCard(
                meeting: meeting,
                onJoinClassroom: () => widget.onOpenClassroom(meeting),
                onOpenMeetLink: meeting.hasMeetLink
                    ? () => _launchMeet(meeting.meetLink)
                    : null,
                onToggleReminder: () =>
                    widget.store.toggleMeetingReminder(meeting.id),
                onEditMeetLink: () => _editMeetLink(meeting),
              ),
            ),
          ),
      ],
    );
  }
}
