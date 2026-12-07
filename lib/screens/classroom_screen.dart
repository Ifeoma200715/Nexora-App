import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/classroom_media_service.dart';
import '../services/classroom_session_controller.dart';
import '../services/meet_launcher.dart';
import '../theme/nexora_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/whiteboard_stage.dart';

/// Dedicated Virtual Classroom screen supporting live local camera/mic,
/// lecturer prominence, speaker/gallery modes, audio output routing,
/// participant moderation, whiteboard/slides/screen-share, and Google Meet fallback.
class ClassroomScreen extends StatefulWidget {
  const ClassroomScreen({
    super.key,
    required this.meeting,
    required this.localUser,
    required this.mediaService,
    this.groupMembers = const [],
  });

  final ClassMeeting meeting;
  final UserProfile localUser;
  final ClassroomMediaService mediaService;
  final List<GroupMember> groupMembers;

  @override
  State<ClassroomScreen> createState() => _ClassroomScreenState();
}

class _ClassroomScreenState extends State<ClassroomScreen> {
  late final ClassroomSessionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ClassroomSessionController(
      meeting: widget.meeting,
      localUser: widget.localUser,
      mediaService: widget.mediaService,
      groupMembers: widget.groupMembers,
    );
    _controller.initializeClassroomMedia();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openMeetFallback() async {
    if (!widget.meeting.hasMeetLink) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No Google Meet link attached to this session.'),
        ),
      );
      return;
    }
    final ok = await MeetLauncher.openMeetLink(widget.meeting.meetLink);
    if (!mounted || ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not open Google Meet link on this device.'),
      ),
    );
  }

  Future<void> _showAudioOutputSheet() async {
    await _controller.refreshAudioOutputs();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: NexoraColors.navySurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final devices = _controller.audioOutputs;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Audio Output & Speaker Control',
                    style: TextStyle(
                      color: NexoraColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_controller.mediaService.supportsSpeakerphoneToggle)
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Android Speakerphone'),
                      subtitle: const Text(
                        'Route classroom audio through loudspeaker',
                        style: TextStyle(
                          color: NexoraColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      value: _controller.isSpeakerphoneOn,
                      onChanged: (_) => _controller.toggleSpeakerphone(),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'Available Output Devices',
                    style: TextStyle(
                      color: NexoraColors.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (devices.isEmpty)
                    const Text(
                      'No additional audio output devices reported by the OS.',
                      style: TextStyle(
                        color: NexoraColors.textMuted,
                        fontSize: 13,
                      ),
                    )
                  else
                    ...devices.map((device) {
                      final selected =
                          _controller.selectedAudioOutputId == device.deviceId;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          selected
                              ? Icons.volume_up
                              : Icons.headphones_outlined,
                          color: selected
                              ? NexoraColors.activeSpeakerCyan
                              : NexoraColors.textSecondary,
                        ),
                        title: Text(device.label),
                        trailing: selected
                            ? const Icon(
                                Icons.check_circle,
                                color: NexoraColors.activeSpeakerCyan,
                              )
                            : null,
                        onTap: () {
                          _controller.selectAudioOutputDevice(device.deviceId);
                          Navigator.of(context).pop();
                        },
                      );
                    }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showParticipantsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: NexoraColors.navySurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final participants = _controller.participants;
            final isLecturer = _controller.isLocalUserLecturer;

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              builder: (context, scrollController) {
                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  children: [
                    Row(
                      children: [
                        Text(
                          'Participants (${participants.length})',
                          style: const TextStyle(
                            color: NexoraColors.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        if (isLecturer)
                          TextButton.icon(
                            onPressed: _controller.muteAllStudents,
                            icon: const Icon(Icons.mic_off, size: 17),
                            label: const Text('Mute All Students'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...participants.map((p) {
                      final isSpeaking = _controller.activeSpeakerId == p.id;
                      final isPinned = _controller.pinnedParticipantId == p.id;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: NexoraColors.navySurfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSpeaking
                                ? NexoraColors.activeSpeakerCyan
                                : NexoraColors.navyCardBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            NexoraAvatar(
                              initials: p.initials,
                              radius: 19,
                              accentColor: p.role == UserRole.lecturer
                                  ? NexoraColors.deepPurple
                                  : NexoraColors.activeSpeakerCyan,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          p.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: NexoraColors.textPrimary,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      if (p.isHandRaised) ...[
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.front_hand,
                                          size: 15,
                                          color: NexoraColors.warningAmber,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${p.role.label}${isSpeaking ? ' • Speaking' : ''}${!p.canUnmute ? ' • Unmute locked' : ''}',
                                    style: TextStyle(
                                      color: isSpeaking
                                          ? NexoraColors.activeSpeakerCyan
                                          : NexoraColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip:
                                  isPinned ? 'Unpin from stage' : 'Pin to stage',
                              onPressed: () =>
                                  _controller.togglePinParticipant(p.id),
                              icon: Icon(
                                isPinned
                                    ? Icons.push_pin
                                    : Icons.push_pin_outlined,
                                size: 18,
                                color: isPinned
                                    ? NexoraColors.electricPurple
                                    : NexoraColors.textSecondary,
                              ),
                            ),
                            if (isLecturer && !p.isLocalUser) ...[
                              IconButton(
                                tooltip: p.isMicMuted
                                    ? 'Unmute participant'
                                    : 'Mute participant',
                                onPressed: () => _controller
                                    .toggleParticipantMuteByLecturer(p.id),
                                icon: Icon(
                                  p.isMicMuted ? Icons.mic_off : Icons.mic,
                                  size: 19,
                                  color: p.isMicMuted
                                      ? NexoraColors.dangerRed
                                      : NexoraColors.liveGreen,
                                ),
                              ),
                              PopupMenuButton<String>(
                                color: NexoraColors.navySurface,
                                icon: const Icon(Icons.more_vert, size: 18),
                                onSelected: (action) {
                                  switch (action) {
                                    case 'lock':
                                      _controller
                                          .toggleParticipantUnmutePermission(
                                              p.id);
                                    case 'lower_hand':
                                      _controller.lowerHand(p.id);
                                    case 'speaker':
                                      _controller.setActiveSpeaker(p.id);
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'lock',
                                    child: Text(
                                      p.canUnmute
                                          ? 'Lock student unmute'
                                          : 'Allow student unmute',
                                    ),
                                  ),
                                  if (p.isHandRaised)
                                    const PopupMenuItem(
                                      value: 'lower_hand',
                                      child: Text('Lower raised hand'),
                                    ),
                                  if (!p.isMicMuted)
                                    const PopupMenuItem(
                                      value: 'speaker',
                                      child: Text('Spotlight as speaker'),
                                    ),
                                ],
                              ),
                            ] else
                              Icon(
                                p.isMicMuted ? Icons.mic_off : Icons.mic,
                                size: 18,
                                color: p.isMicMuted
                                    ? NexoraColors.dangerRed
                                    : NexoraColors.liveGreen,
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  void _showPresentationPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: NexoraColors.navySurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Presentation & Teaching Tools',
              style: TextStyle(
                color: NexoraColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(
                Icons.draw_outlined,
                color: NexoraColors.activeSpeakerCyan,
              ),
              title: const Text('Whiteboard & Typed Explanation'),
              subtitle: const Text('Draw diagrams or type notes during class'),
              onTap: () {
                Navigator.of(context).pop();
                _controller
                    .openPresentationStage(PresentationStageMode.whiteboard);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.slideshow_outlined,
                color: NexoraColors.electricPurple,
              ),
              title: const Text('Lecture Slides'),
              subtitle: const Text('Present structured course slides'),
              onTap: () {
                Navigator.of(context).pop();
                _controller.openPresentationStage(PresentationStageMode.slides);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.screen_share_outlined,
                color: NexoraColors.liveGreen,
              ),
              title: const Text('Share Screen'),
              subtitle: const Text(
                'Capture your screen via WebRTC getDisplayMedia',
              ),
              onTap: () {
                Navigator.of(context).pop();
                _controller
                    .openPresentationStage(PresentationStageMode.screenShare);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final raisedCount =
            _controller.participants.where((p) => p.isHandRaised).length;

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: NexoraColors.classroomStageGradient,
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _ClassroomTopBar(
                    meeting: widget.meeting,
                    viewMode: _controller.viewMode,
                    participantCount: _controller.participants.length,
                    raisedHandCount: raisedCount,
                    onViewModeChanged: _controller.setViewMode,
                    onOpenParticipants: _showParticipantsSheet,
                    onOpenMeet:
                        widget.meeting.hasMeetLink ? _openMeetFallback : null,
                    onLeaveClass: () => Navigator.of(context).pop(),
                  ),
                  _StatusStrip(
                    controller: _controller,
                    onRetryPermissions: _controller.retryPermissionsAndMedia,
                    onOpenSettings:
                        _controller.mediaService.openDeviceAppSettings,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                      child: _ClassroomMainArea(
                        controller: _controller,
                        onExpandStage: () => _controller.setStageFocused(true),
                      ),
                    ),
                  ),
                  _ClassroomControlsBar(
                    controller: _controller,
                    onOpenAudioOutputs: _showAudioOutputSheet,
                    onOpenPresentation: _showPresentationPicker,
                    onOpenParticipants: _showParticipantsSheet,
                    onLeaveClass: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ClassroomTopBar extends StatelessWidget {
  const _ClassroomTopBar({
    required this.meeting,
    required this.viewMode,
    required this.participantCount,
    required this.raisedHandCount,
    required this.onViewModeChanged,
    required this.onOpenParticipants,
    required this.onLeaveClass,
    this.onOpenMeet,
  });

  final ClassMeeting meeting;
  final ClassroomViewMode viewMode;
  final int participantCount;
  final int raisedHandCount;
  final ValueChanged<ClassroomViewMode> onViewModeChanged;
  final VoidCallback onOpenParticipants;
  final VoidCallback onLeaveClass;
  final VoidCallback? onOpenMeet;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: NexoraColors.navyCardBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meeting.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: NexoraColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${meeting.groupName} • Host: ${meeting.hostName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: NexoraColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (onOpenMeet != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: OutlinedButton.icon(
                    onPressed: onOpenMeet,
                    icon: const Icon(Icons.open_in_new, size: 15),
                    label: const Text('Meet'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ElevatedButton.icon(
                onPressed: onLeaveClass,
                icon: const Icon(Icons.call_end, size: 16),
                label: const Text('Leave Class'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: NexoraColors.dangerRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SegmentedButton<ClassroomViewMode>(
                segments: const [
                  ButtonSegment(
                    value: ClassroomViewMode.speaker,
                    icon: Icon(Icons.person_pin_outlined, size: 15),
                    label: Text('Speaker'),
                  ),
                  ButtonSegment(
                    value: ClassroomViewMode.gallery,
                    icon: Icon(Icons.grid_view_outlined, size: 15),
                    label: Text('Gallery'),
                  ),
                ],
                selected: {viewMode},
                onSelectionChanged: (set) => onViewModeChanged(set.first),
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: onOpenParticipants,
                icon: Icon(
                  raisedHandCount > 0
                      ? Icons.front_hand
                      : Icons.people_outline,
                  size: 16,
                  color: raisedHandCount > 0
                      ? NexoraColors.warningAmber
                      : NexoraColors.textPrimary,
                ),
                label: Text(
                  raisedHandCount > 0
                      ? '$participantCount ($raisedHandCount raised)'
                      : '$participantCount present',
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  textStyle: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.controller,
    required this.onRetryPermissions,
    required this.onOpenSettings,
  });

  final ClassroomSessionController controller;
  final VoidCallback onRetryPermissions;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final perms = controller.permissions;
    final showPermissionPrompt = !perms.allGranted && !controller.isInitializingMedia;
    final statusText = controller.statusMessage ??
        controller.mediaService.signallingGateway.statusLabel;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      color: NexoraColors.navySurface.withValues(alpha: 0.7),
      child: Row(
        children: [
          Icon(
            controller.isInitializingMedia
                ? Icons.sync
                : (controller.hasHardwareVideo
                    ? Icons.sensors
                    : Icons.info_outline),
            size: 15,
            color: controller.hasHardwareVideo
                ? NexoraColors.liveGreen
                : NexoraColors.activeSpeakerCyan,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              controller.isInitializingMedia
                  ? 'Initializing local camera and microphone...'
                  : statusText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: NexoraColors.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ),
          if (showPermissionPrompt) ...[
            TextButton(
              onPressed: onRetryPermissions,
              child: const Text('Grant Access'),
            ),
            if (perms.anyPermanentlyDenied)
              TextButton(
                onPressed: onOpenSettings,
                child: const Text('Settings'),
              ),
          ],
        ],
      ),
    );
  }
}

class _ClassroomMainArea extends StatelessWidget {
  const _ClassroomMainArea({
    required this.controller,
    required this.onExpandStage,
  });

  final ClassroomSessionController controller;
  final VoidCallback onExpandStage;

  @override
  Widget build(BuildContext context) {
    final hasStage = controller.hasActivePresentation;
    final stageFocused = hasStage && controller.isStageFocused;

    if (stageFocused) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 820;
          final mainParticipant = controller.mainStageParticipant;
          final videoStrip = Column(
            children: [
              Expanded(
                flex: 3,
                child: _ParticipantTile(
                  participant: mainParticipant,
                  controller: controller,
                  isProminent: true,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: controller.participants.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final p = controller.participants[index];
                    return SizedBox(
                      width: 145,
                      child: _ParticipantTile(
                        participant: p,
                        controller: controller,
                        compact: true,
                      ),
                    );
                  },
                ),
              ),
            ],
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(
                  flex: 7,
                  child: WhiteboardStage(controller: controller),
                ),
                const SizedBox(width: 12),
                Expanded(flex: 3, child: videoStrip),
              ],
            );
          }

          return Column(
            children: [
              Expanded(
                flex: 6,
                child: WhiteboardStage(controller: controller),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 122,
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _ParticipantTile(
                        participant: mainParticipant,
                        controller: controller,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 3,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: controller.participants
                            .where((p) => p.id != mainParticipant.id)
                            .length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final others = controller.participants
                              .where((p) => p.id != mainParticipant.id)
                              .toList();
                          return SizedBox(
                            width: 132,
                            child: _ParticipantTile(
                              participant: others[idx],
                              controller: controller,
                              compact: true,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );
    }

    if (controller.viewMode == ClassroomViewMode.gallery) {
      return Column(
        children: [
          if (hasStage)
            _MinimizedStageBanner(
              mode: controller.stageMode,
              onExpand: onExpandStage,
            ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 820 ? 3 : 2;
                return GridView.builder(
                  itemCount: controller.participants.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.25,
                  ),
                  itemBuilder: (context, index) {
                    return _ParticipantTile(
                      participant: controller.participants[index],
                      controller: controller,
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
    }

    // Speaker View: prominent lecturer / active speaker + student tiles strip.
    final mainParticipant = controller.mainStageParticipant;
    final secondaryParticipants = controller.participants
        .where((p) => p.id != mainParticipant.id)
        .toList();

    return Column(
      children: [
        if (hasStage)
          _MinimizedStageBanner(
            mode: controller.stageMode,
            onExpand: onExpandStage,
          ),
        Expanded(
          child: _ParticipantTile(
            participant: mainParticipant,
            controller: controller,
            isProminent: true,
          ),
        ),
        if (secondaryParticipants.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 122,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: secondaryParticipants.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                return SizedBox(
                  width: 168,
                  child: _ParticipantTile(
                    participant: secondaryParticipants[index],
                    controller: controller,
                    compact: true,
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _MinimizedStageBanner extends StatelessWidget {
  const _MinimizedStageBanner({
    required this.mode,
    required this.onExpand,
  });

  final PresentationStageMode mode;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final label = switch (mode) {
      PresentationStageMode.whiteboard => 'Whiteboard / Live Notes active',
      PresentationStageMode.slides => 'Lecture Slides active',
      PresentationStageMode.screenShare => 'Screen Share active',
      PresentationStageMode.none => '',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: NexoraColors.deepPurple.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: NexoraColors.electricPurple.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.present_to_all,
            size: 16,
            color: NexoraColors.activeSpeakerCyan,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: NexoraColors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onExpand,
            child: const Text('Expand View'),
          ),
        ],
      ),
    );
  }
}

class _ParticipantTile extends StatelessWidget {
  const _ParticipantTile({
    required this.participant,
    required this.controller,
    this.isProminent = false,
    this.compact = false,
  });

  final ClassroomParticipant participant;
  final ClassroomSessionController controller;
  final bool isProminent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isSpeaking = controller.activeSpeakerId == participant.id;
    final isPinned = controller.pinnedParticipantId == participant.id;
    final showLocalVideo = participant.isLocalUser &&
        controller.isCameraOn &&
        controller.hasHardwareVideo;

    return InkWell(
      onTap: () => controller.togglePinParticipant(participant.id),
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: NexoraColors.heroGradient,
          border: Border.all(
            color: isSpeaking
                ? NexoraColors.activeSpeakerCyan
                : (participant.role == UserRole.lecturer && isProminent
                    ? NexoraColors.electricPurple.withValues(alpha: 0.6)
                    : NexoraColors.navyCardBorder),
            width: isSpeaking ? 2.4 : 1.2,
          ),
          boxShadow: isSpeaking
              ? [
                  BoxShadow(
                    color: NexoraColors.activeSpeakerCyan.withValues(alpha: 0.25),
                    blurRadius: 16,
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (showLocalVideo)
              controller.mediaService.buildLocalVideoView(
                mirror: true,
                placeholderBuilder: (_) => _AvatarPlaceholder(
                  participant: participant,
                  compact: compact,
                ),
              )
            else
              _AvatarPlaceholder(
                participant: participant,
                compact: compact,
              ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      participant.role.label,
                      style: TextStyle(
                        color: participant.role == UserRole.lecturer
                            ? NexoraColors.electricPurple
                            : NexoraColors.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isSpeaking) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: NexoraColors.activeSpeakerCyan
                            .withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.graphic_eq,
                            size: 11,
                            color: NexoraColors.navyBackground,
                          ),
                          SizedBox(width: 3),
                          Text(
                            'Speaking',
                            style: TextStyle(
                              color: NexoraColors.navyBackground,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (participant.isHandRaised)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: NexoraColors.warningAmber,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.front_hand,
                        size: 13,
                        color: Colors.black,
                      ),
                    ),
                  if (isPinned) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.push_pin,
                        size: 12,
                        color: NexoraColors.electricPurple,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.58),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      participant.isMicMuted ? Icons.mic_off : Icons.mic,
                      size: 14,
                      color: participant.isMicMuted
                          ? NexoraColors.dangerRed
                          : NexoraColors.liveGreen,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        participant.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarPlaceholder extends StatelessWidget {
  const _AvatarPlaceholder({
    required this.participant,
    required this.compact,
  });

  final ClassroomParticipant participant;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NexoraAvatar(
            initials: participant.initials,
            radius: compact ? 20 : 34,
            accentColor: participant.role == UserRole.lecturer
                ? NexoraColors.deepPurple
                : NexoraColors.activeSpeakerCyan,
          ),
          if (!compact) ...[
            const SizedBox(height: 10),
            Text(
              participant.isLocalUser
                  ? 'Camera off or unavailable'
                  : 'Remote video awaits WebRTC signalling',
              style: const TextStyle(
                color: NexoraColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClassroomControlsBar extends StatelessWidget {
  const _ClassroomControlsBar({
    required this.controller,
    required this.onOpenAudioOutputs,
    required this.onOpenPresentation,
    required this.onOpenParticipants,
    required this.onLeaveClass,
  });

  final ClassroomSessionController controller;
  final VoidCallback onOpenAudioOutputs;
  final VoidCallback onOpenPresentation;
  final VoidCallback onOpenParticipants;
  final VoidCallback onLeaveClass;

  @override
  Widget build(BuildContext context) {
    final isLecturer = controller.isLocalUserLecturer;
    final handRaised = controller.localParticipant.isHandRaised;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: NexoraColors.navySurface,
        border: Border(
          top: BorderSide(color: NexoraColors.navyCardBorder),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _ControlButton(
              icon: controller.isMicMuted ? Icons.mic_off : Icons.mic,
              label: controller.isMicMuted ? 'Unmute' : 'Mute',
              active: !controller.isMicMuted,
              danger: controller.isMicMuted,
              onTap: controller.toggleMicrophone,
            ),
            const SizedBox(width: 8),
            _ControlButton(
              icon: controller.isCameraOn
                  ? Icons.videocam
                  : Icons.videocam_off_outlined,
              label: controller.isCameraOn ? 'Cam On' : 'Cam Off',
              active: controller.isCameraOn,
              danger: !controller.isCameraOn,
              onTap: controller.toggleCamera,
            ),
            const SizedBox(width: 8),
            _ControlButton(
              icon: Icons.cameraswitch_outlined,
              label: 'Flip Cam',
              onTap: controller.switchCamera,
            ),
            const SizedBox(width: 8),
            _ControlButton(
              icon: controller.isSpeakerphoneOn
                  ? Icons.volume_up
                  : Icons.headphones,
              label: 'Audio',
              active: controller.isSpeakerphoneOn,
              onTap: onOpenAudioOutputs,
            ),
            const SizedBox(width: 8),
            _ControlButton(
              icon: Icons.draw_outlined,
              label: 'Board / Present',
              active: controller.hasActivePresentation,
              onTap: onOpenPresentation,
            ),
            const SizedBox(width: 8),
            if (isLecturer)
              _ControlButton(
                icon: Icons.admin_panel_settings_outlined,
                label: 'Mute Class',
                onTap: controller.muteAllStudents,
              )
            else
              _ControlButton(
                icon: Icons.front_hand_outlined,
                label: handRaised ? 'Lower Hand' : 'Raise Hand',
                active: handRaised,
                onTap: controller.toggleLocalHandRaise,
              ),
            const SizedBox(width: 8),
            _ControlButton(
              icon: Icons.people_outline,
              label: 'Roster',
              onTap: onOpenParticipants,
            ),
            const SizedBox(width: 8),
            _ControlButton(
              icon: Icons.call_end,
              label: 'Leave',
              danger: true,
              onTap: onLeaveClass,
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final bgColor = danger
        ? NexoraColors.dangerRed.withValues(alpha: 0.2)
        : (active
            ? NexoraColors.deepPurple.withValues(alpha: 0.34)
            : NexoraColors.navySurfaceElevated);
    final fgColor = danger
        ? NexoraColors.dangerRed
        : (active ? NexoraColors.activeSpeakerCyan : NexoraColors.textPrimary);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minWidth: 68),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: danger
                ? NexoraColors.dangerRed.withValues(alpha: 0.45)
                : (active
                    ? NexoraColors.electricPurple
                    : NexoraColors.navyCardBorder),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: fgColor),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: fgColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
