import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../theme/nexora_theme.dart';

/// Formats a [DateTime] into a clean readable string without extra locale deps.
String formatMeetingDateTime(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final dateOnly = DateTime(dt.year, dt.month, dt.day);
  final diffDays = dateOnly.difference(today).inDays;

  final dayLabel = switch (diffDays) {
    0 => 'Today',
    1 => 'Tomorrow',
    _ => '${months[dt.month - 1]} ${dt.day}',
  };

  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  return '$dayLabel • $hour12:$minute $period';
}

/// Returns a concise relative status label for an upcoming meeting.
String formatMeetingCountdown(DateTime scheduledAt, {DateTime? now}) {
  final ref = now ?? DateTime.now();
  final diff = scheduledAt.difference(ref);
  if (diff.inMinutes <= 0 && diff.inMinutes >= -60) {
    return 'Starting now';
  }
  if (diff.inMinutes < 60 && diff.inMinutes > 0) {
    return 'In ${diff.inMinutes}m';
  }
  if (diff.inHours < 24 && diff.inHours > 0) {
    return 'In ${diff.inHours}h';
  }
  if (diff.inDays >= 1) {
    return 'In ${diff.inDays}d';
  }
  return 'Scheduled';
}

/// Circular gradient avatar with initials.
class NexoraAvatar extends StatelessWidget {
  const NexoraAvatar({
    super.key,
    required this.initials,
    this.radius = 22,
    this.accentColor = NexoraColors.deepPurple,
  });

  final String initials;
  final double radius;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor,
            NexoraColors.indigoGlow,
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.68,
        ),
      ),
    );
  }
}

/// Section header with title and optional action button.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: NexoraColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: NexoraColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

/// Group card displaying group name, member count, and next meeting.
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.group,
    required this.nextMeeting,
    required this.onTap,
    required this.onJoinClassroom,
    this.width,
  });

  final StudyGroup group;
  final ClassMeeting? nextMeeting;
  final VoidCallback onTap;
  final VoidCallback onJoinClassroom;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  NexoraColors.navySurface,
                  group.accentColor.withValues(alpha: 0.14),
                ],
              ),
              border: Border.all(color: NexoraColors.navyCardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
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
                        border: Border.all(
                          color: group.accentColor.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        group.courseCode,
                        style: TextStyle(
                          color: group.accentColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.group_outlined,
                      size: 16,
                      color: NexoraColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${group.memberCount} members',
                      style: const TextStyle(
                        color: NexoraColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  group.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: NexoraColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  nextMeeting != null
                      ? 'Next: ${nextMeeting!.title} (${formatMeetingDateTime(nextMeeting!.scheduledAt)})'
                      : 'No upcoming meeting scheduled',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: NexoraColors.textSecondary,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onTap,
                        icon: const Icon(Icons.people_outline, size: 16),
                        label: const Text('Members'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onJoinClassroom,
                        icon: const Icon(Icons.videocam_outlined, size: 16),
                        label: const Text('Classroom'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Meeting card showing time, reminder status, Google Meet launch, and Classroom join.
class MeetingCard extends StatelessWidget {
  const MeetingCard({
    super.key,
    required this.meeting,
    required this.onJoinClassroom,
    this.onOpenMeetLink,
    this.onToggleReminder,
    this.onEditMeetLink,
  });

  final ClassMeeting meeting;
  final VoidCallback onJoinClassroom;
  final VoidCallback? onOpenMeetLink;
  final VoidCallback? onToggleReminder;
  final VoidCallback? onEditMeetLink;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isLive = meeting.isLiveAt(now);
    final reminderDue = meeting.isReminderDueAt(now);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NexoraColors.navySurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLive
              ? NexoraColors.electricPurple.withValues(alpha: 0.7)
              : NexoraColors.navyCardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isLive
                          ? NexoraColors.liveGreen
                          : NexoraColors.deepPurple)
                      .withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isLive ? Icons.circle : Icons.schedule,
                      size: isLive ? 8 : 13,
                      color: isLive
                          ? NexoraColors.liveGreen
                          : NexoraColors.electricPurple,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isLive
                          ? 'Live window'
                          : formatMeetingCountdown(meeting.scheduledAt, now: now),
                      style: TextStyle(
                        color: isLive
                            ? NexoraColors.liveGreen
                            : NexoraColors.electricPurple,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  meeting.groupName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: NexoraColors.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (onToggleReminder != null)
                IconButton(
                  tooltip: meeting.reminderEnabled
                      ? 'Reminder ${meeting.reminderMinutesBefore}m before (tap to mute)'
                      : 'Enable reminder',
                  onPressed: onToggleReminder,
                  icon: Icon(
                    meeting.reminderEnabled
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    size: 20,
                    color: reminderDue
                        ? NexoraColors.warningAmber
                        : (meeting.reminderEnabled
                            ? NexoraColors.activeSpeakerCyan
                            : NexoraColors.textMuted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            meeting.title,
            style: const TextStyle(
              color: NexoraColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: NexoraColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${formatMeetingDateTime(meeting.scheduledAt)} (${meeting.durationMinutes}m)',
                    style: const TextStyle(
                      color: NexoraColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 14,
                    color: NexoraColors.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    meeting.hostName,
                    style: const TextStyle(
                      color: NexoraColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (meeting.reminderEnabled && meeting.reminderMinutesBefore > 0) ...[
            const SizedBox(height: 6),
            Text(
              reminderDue
                  ? 'Reminder active: session starts soon (${meeting.reminderMinutesBefore}m window)'
                  : 'Reminder set: ${meeting.reminderMinutesBefore} min before start',
              style: TextStyle(
                color: reminderDue
                    ? NexoraColors.warningAmber
                    : NexoraColors.textMuted,
                fontSize: 12,
                fontWeight: reminderDue ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: onJoinClassroom,
                icon: const Icon(Icons.video_call_outlined, size: 18),
                label: const Text('Join Classroom'),
              ),
              if (meeting.hasMeetLink && onOpenMeetLink != null)
                OutlinedButton.icon(
                  onPressed: onOpenMeetLink,
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Google Meet'),
                )
              else if (onEditMeetLink != null)
                OutlinedButton.icon(
                  onPressed: onEditMeetLink,
                  icon: const Icon(Icons.add_link, size: 16),
                  label: const Text('Add Meet Link'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
