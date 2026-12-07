import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/meet_launcher.dart';
import '../services/nexora_store.dart';
import '../theme/nexora_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/create_group_sheet.dart';
import '../widgets/schedule_meeting_sheet.dart';
import 'groups_screen.dart';

/// Dashboard home screen with welcome header, groups, and upcoming meetings.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onOpenProfile,
    required this.onOpenClassroom,
  });

  final NexoraStore store;
  final VoidCallback onOpenProfile;
  final void Function(ClassMeeting meeting) onOpenClassroom;

  Future<void> _launchMeet(BuildContext context, String? link) async {
    final launched = await MeetLauncher.openMeetLink(link);
    if (!context.mounted) return;
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open Google Meet link on this device.'),
        ),
      );
    }
  }

  void _joinInstantGroupClassroom(StudyGroup group) {
    final next = store.nextMeetingForGroup(group.id);
    if (next != null) {
      onOpenClassroom(next);
      return;
    }
    onOpenClassroom(
      ClassMeeting(
        id: 'instant_${group.id}',
        title: '${group.name} Live Session',
        groupId: group.id,
        groupName: group.name,
        hostName: store.profile.name,
        scheduledAt: DateTime.now(),
        durationMinutes: 60,
        meetLink: group.defaultMeetLink,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = store.profile;
    final groups = store.groups;
    final upcoming = store.upcomingMeetings();
    final dueReminders = store.dueReminderMeetings();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _WelcomeHeader(
                profile: profile,
                onAvatarTap: onOpenProfile,
              ),
              const SizedBox(height: 16),
              if (dueReminders.isNotEmpty) ...[
                _ReminderBanner(
                  meeting: dueReminders.first,
                  onJoin: () => onOpenClassroom(dueReminders.first),
                ),
                const SizedBox(height: 16),
              ],
              _LiveClassroomHeroCard(
                featuredMeeting: upcoming.isNotEmpty ? upcoming.first : null,
                role: profile.role,
                onJoinNow: () {
                  if (upcoming.isNotEmpty) {
                    onOpenClassroom(upcoming.first);
                  } else if (groups.isNotEmpty) {
                    _joinInstantGroupClassroom(groups.first);
                  }
                },
                onOpenMeet: upcoming.isNotEmpty && upcoming.first.hasMeetLink
                    ? () => _launchMeet(context, upcoming.first.meetLink)
                    : null,
              ),
              const SizedBox(height: 24),
              SectionHeader(
                title: 'My Groups',
                subtitle: '${groups.length} active study cohorts',
                action: ElevatedButton.icon(
                  onPressed: () => showCreateGroupSheet(context, store),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Create Group'),
                ),
              ),
              const SizedBox(height: 12),
              if (groups.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No groups yet. Create your first group to collaborate.',
                      style: TextStyle(color: NexoraColors.textSecondary),
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 720) {
                      return Wrap(
                        spacing: 14,
                        runSpacing: 14,
                        children: groups.map((group) {
                          final cardWidth = (constraints.maxWidth - 14) / 2;
                          return GroupCard(
                            width: cardWidth,
                            group: group,
                            nextMeeting: store.nextMeetingForGroup(group.id),
                            onTap: () => showGroupDetailSheet(
                              context,
                              store: store,
                              groupId: group.id,
                              onJoinClassroom: onOpenClassroom,
                            ),
                            onJoinClassroom: () =>
                                _joinInstantGroupClassroom(group),
                          );
                        }).toList(),
                      );
                    }
                    return SizedBox(
                      height: 210,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: groups.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final group = groups[index];
                          return GroupCard(
                            width: 285,
                            group: group,
                            nextMeeting: store.nextMeetingForGroup(group.id),
                            onTap: () => showGroupDetailSheet(
                              context,
                              store: store,
                              groupId: group.id,
                              onJoinClassroom: onOpenClassroom,
                            ),
                            onJoinClassroom: () =>
                                _joinInstantGroupClassroom(group),
                          );
                        },
                      ),
                    );
                  },
                ),
              const SizedBox(height: 26),
              SectionHeader(
                title: 'Upcoming Meetings',
                subtitle: '${upcoming.length} scheduled sessions',
                action: OutlinedButton.icon(
                  onPressed: () => showScheduleMeetingSheet(context, store),
                  icon: const Icon(Icons.calendar_add_on_outlined, size: 18),
                  label: const Text('Schedule Meeting'),
                ),
              ),
              const SizedBox(height: 12),
              if (upcoming.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No upcoming meetings scheduled. Tap "Schedule Meeting" to add one.',
                      style: TextStyle(color: NexoraColors.textSecondary),
                    ),
                  ),
                )
              else
                ...upcoming.map(
                  (meeting) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: MeetingCard(
                      meeting: meeting,
                      onJoinClassroom: () => onOpenClassroom(meeting),
                      onOpenMeetLink: meeting.hasMeetLink
                          ? () => _launchMeet(context, meeting.meetLink)
                          : null,
                      onToggleReminder: () =>
                          store.toggleMeetingReminder(meeting.id),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.profile,
    required this.onAvatarTap,
  });

  final UserProfile profile;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: NexoraColors.accentGradient,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'NEXORA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    profile.role.label,
                    style: const TextStyle(
                      color: NexoraColors.activeSpeakerCyan,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Welcome back, ${profile.name}',
                style: const TextStyle(
                  color: NexoraColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                profile.department,
                style: const TextStyle(
                  color: NexoraColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Open Profile',
          child: InkWell(
            onTap: onAvatarTap,
            borderRadius: BorderRadius.circular(28),
            child: NexoraAvatar(
              initials: profile.initials,
              radius: 25,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReminderBanner extends StatelessWidget {
  const _ReminderBanner({
    required this.meeting,
    required this.onJoin,
  });

  final ClassMeeting meeting;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: NexoraColors.warningAmber.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: NexoraColors.warningAmber.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_active,
            color: NexoraColors.warningAmber,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reminder: ${meeting.title}',
                  style: const TextStyle(
                    color: NexoraColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  formatMeetingDateTime(meeting.scheduledAt),
                  style: const TextStyle(
                    color: NexoraColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onJoin,
            child: const Text('Enter'),
          ),
        ],
      ),
    );
  }
}

class _LiveClassroomHeroCard extends StatelessWidget {
  const _LiveClassroomHeroCard({
    required this.featuredMeeting,
    required this.role,
    required this.onJoinNow,
    this.onOpenMeet,
  });

  final ClassMeeting? featuredMeeting;
  final UserRole role;
  final VoidCallback onJoinNow;
  final VoidCallback? onOpenMeet;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: NexoraColors.heroGradient,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: NexoraColors.electricPurple.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: NexoraColors.deepPurple.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: NexoraColors.deepPurple.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cast_for_education,
                      size: 15,
                      color: NexoraColors.activeSpeakerCyan,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Virtual Classroom',
                      style: TextStyle(
                        color: NexoraColors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                role == UserRole.lecturer ? 'Host Mode' : 'Student Mode',
                style: const TextStyle(
                  color: NexoraColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            featuredMeeting?.title ?? 'Open Nexora Virtual Classroom',
            style: const TextStyle(
              color: NexoraColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            featuredMeeting != null
                ? '${featuredMeeting!.groupName} • ${formatMeetingDateTime(featuredMeeting!.scheduledAt)}'
                : 'Launch camera preview, speaker routing, slides, and live whiteboard.',
            style: const TextStyle(
              color: NexoraColors.textSecondary,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: onJoinNow,
                icon: const Icon(Icons.video_call, size: 20),
                label: Text(
                  role == UserRole.lecturer
                      ? 'Start Classroom'
                      : 'Join Classroom',
                ),
              ),
              if (onOpenMeet != null)
                OutlinedButton.icon(
                  onPressed: onOpenMeet,
                  icon: const Icon(Icons.open_in_new, size: 17),
                  label: const Text('Join via Google Meet'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
