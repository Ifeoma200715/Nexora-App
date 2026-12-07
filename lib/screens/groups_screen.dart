import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/meet_launcher.dart';
import '../services/nexora_store.dart';
import '../theme/nexora_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/create_group_sheet.dart';
import '../widgets/schedule_meeting_sheet.dart';

/// Groups management screen for creating cohorts and managing members.
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({
    super.key,
    required this.store,
    required this.onOpenClassroom,
  });

  final NexoraStore store;
  final void Function(ClassMeeting meeting) onOpenClassroom;

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  String _query = '';

  void _openClassroomForGroup(StudyGroup group) {
    final next = widget.store.nextMeetingForGroup(group.id);
    if (next != null) {
      widget.onOpenClassroom(next);
      return;
    }
    widget.onOpenClassroom(
      ClassMeeting(
        id: 'group_${group.id}',
        title: '${group.name} Lecture',
        groupId: group.id,
        groupName: group.name,
        hostName: widget.store.profile.name,
        scheduledAt: DateTime.now(),
        durationMinutes: 60,
        meetLink: group.defaultMeetLink,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = widget.store.groups.where((g) {
      if (_query.trim().isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return g.name.toLowerCase().contains(q) ||
          g.courseCode.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        SectionHeader(
          title: 'Study Groups',
          subtitle: 'Manage courses, cohorts, and participants',
          action: ElevatedButton.icon(
            onPressed: () => showCreateGroupSheet(context, widget.store),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New Group'),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search by group name or course code...',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: 16),
        if (groups.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'No matching groups found.',
                style: TextStyle(color: NexoraColors.textSecondary),
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 720) {
                final cardWidth = (constraints.maxWidth - 14) / 2;
                return Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: groups
                      .map(
                        (group) => GroupCard(
                          width: cardWidth,
                          group: group,
                          nextMeeting:
                              widget.store.nextMeetingForGroup(group.id),
                          onTap: () => showGroupDetailSheet(
                            context,
                            store: widget.store,
                            groupId: group.id,
                            onJoinClassroom: widget.onOpenClassroom,
                          ),
                          onJoinClassroom: () => _openClassroomForGroup(group),
                        ),
                      )
                      .toList(),
                );
              }
              return Column(
                children: groups
                    .map(
                      (group) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GroupCard(
                          group: group,
                          nextMeeting:
                              widget.store.nextMeetingForGroup(group.id),
                          onTap: () => showGroupDetailSheet(
                            context,
                            store: widget.store,
                            groupId: group.id,
                            onJoinClassroom: widget.onOpenClassroom,
                          ),
                          onJoinClassroom: () => _openClassroomForGroup(group),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }
}

/// Opens a detailed view for a group showing members, add-member action,
/// scheduled meetings, Google Meet link, and Classroom launch.
Future<void> showGroupDetailSheet(
  BuildContext context, {
  required NexoraStore store,
  required String groupId,
  required void Function(ClassMeeting meeting) onJoinClassroom,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NexoraColors.navySurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _GroupDetailSheet(
      store: store,
      groupId: groupId,
      onJoinClassroom: onJoinClassroom,
    ),
  );
}

class _GroupDetailSheet extends StatelessWidget {
  const _GroupDetailSheet({
    required this.store,
    required this.groupId,
    required this.onJoinClassroom,
  });

  final NexoraStore store;
  final String groupId;
  final void Function(ClassMeeting meeting) onJoinClassroom;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final group = store.groupById(groupId);
        if (group == null) return const SizedBox.shrink();
        final nextMeeting = store.nextMeetingForGroup(group.id);

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: group.accentColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        group.courseCode,
                        style: TextStyle(
                          color: group.accentColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  group.name,
                  style: const TextStyle(
                    color: NexoraColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (group.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    group.description,
                    style: const TextStyle(
                      color: NexoraColors.textSecondary,
                      fontSize: 13.5,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onJoinClassroom(
                          nextMeeting ??
                              ClassMeeting(
                                id: 'instant_${group.id}',
                                title: '${group.name} Classroom',
                                groupId: group.id,
                                groupName: group.name,
                                hostName: store.profile.name,
                                scheduledAt: DateTime.now(),
                                durationMinutes: 60,
                                meetLink: group.defaultMeetLink,
                              ),
                        );
                      },
                      icon: const Icon(Icons.video_call_outlined),
                      label: const Text('Enter Classroom'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showScheduleMeetingSheet(
                        context,
                        store,
                        initialGroup: group,
                      ),
                      icon: const Icon(Icons.event_outlined),
                      label: const Text('Schedule Meeting'),
                    ),
                    if (group.defaultMeetLink != null)
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await MeetLauncher.openMeetLink(
                            group.defaultMeetLink,
                          );
                          if (!context.mounted || ok) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Unable to open Google Meet link.'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Google Meet'),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Text(
                      'Members (${group.memberCount})',
                      style: const TextStyle(
                        color: NexoraColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => showAddMemberSheet(
                        context,
                        store: store,
                        group: group,
                      ),
                      icon: const Icon(Icons.person_add_alt_1, size: 18),
                      label: const Text('Add Member'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...group.members.map(
                  (member) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: NexoraColors.navySurfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: NexoraColors.navyCardBorder),
                    ),
                    child: Row(
                      children: [
                        NexoraAvatar(
                          initials: member.initials,
                          radius: 18,
                          accentColor: member.role == UserRole.lecturer
                              ? NexoraColors.deepPurple
                              : NexoraColors.activeSpeakerCyan,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.name,
                                style: const TextStyle(
                                  color: NexoraColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${member.role.label} • ${member.email}',
                                style: const TextStyle(
                                  color: NexoraColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (group.members.length > 1)
                          IconButton(
                            tooltip: 'Remove member',
                            onPressed: () => store.removeMemberFromGroup(
                              groupId: group.id,
                              memberId: member.id,
                            ),
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              size: 18,
                              color: NexoraColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
