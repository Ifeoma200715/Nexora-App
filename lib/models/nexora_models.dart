import 'package:material_ui/material_ui.dart';

/// User role inside Nexora groups and virtual classrooms.
enum UserRole {
  lecturer,
  student,
}

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
        UserRole.lecturer => 'Lecturer',
        UserRole.student => 'Student',
      };
}

/// Active user's profile and preferences.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.department,
    required this.role,
    this.preferSpeakerphone = true,
  });

  final String id;
  final String name;
  final String email;
  final String department;
  final UserRole role;
  final bool preferSpeakerphone;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'NX';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? department,
    UserRole? role,
    bool? preferSpeakerphone,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      department: department ?? this.department,
      role: role ?? this.role,
      preferSpeakerphone: preferSpeakerphone ?? this.preferSpeakerphone,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'department': department,
        'role': role.name,
        'preferSpeakerphone': preferSpeakerphone,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String? ?? 'user_1',
      name: json['name'] as String? ?? 'Ifeoma Goodness',
      email: json['email'] as String? ?? 'ifeoma.goodness@nexora.edu',
      department: json['department'] as String? ?? 'Computer Science',
      role: UserRole.values.firstWhere(
        (r) => r.name == json['role'],
        orElse: () => UserRole.lecturer,
      ),
      preferSpeakerphone: json['preferSpeakerphone'] as bool? ?? true,
    );
  }
}

/// Member belonging to a [StudyGroup].
class GroupMember {
  const GroupMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
      };

  factory GroupMember.fromJson(Map<String, dynamic> json) {
    return GroupMember(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Member',
      email: json['email'] as String? ?? '',
      role: UserRole.values.firstWhere(
        (r) => r.name == json['role'],
        orElse: () => UserRole.student,
      ),
    );
  }
}

/// Academic collaboration group or course cohort.
class StudyGroup {
  const StudyGroup({
    required this.id,
    required this.name,
    required this.courseCode,
    required this.description,
    required this.accentColorValue,
    required this.members,
    this.defaultMeetLink,
  });

  final String id;
  final String name;
  final String courseCode;
  final String description;
  final int accentColorValue;
  final List<GroupMember> members;
  final String? defaultMeetLink;

  int get memberCount => members.length;

  Color get accentColor => Color(accentColorValue);

  StudyGroup copyWith({
    String? id,
    String? name,
    String? courseCode,
    String? description,
    int? accentColorValue,
    List<GroupMember>? members,
    String? defaultMeetLink,
  }) {
    return StudyGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      courseCode: courseCode ?? this.courseCode,
      description: description ?? this.description,
      accentColorValue: accentColorValue ?? this.accentColorValue,
      members: members ?? this.members,
      defaultMeetLink: defaultMeetLink ?? this.defaultMeetLink,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'courseCode': courseCode,
        'description': description,
        'accentColorValue': accentColorValue,
        'members': members.map((m) => m.toJson()).toList(),
        'defaultMeetLink': defaultMeetLink,
      };

  factory StudyGroup.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? const [];
    return StudyGroup(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Untitled Group',
      courseCode: json['courseCode'] as String? ?? 'GEN 101',
      description: json['description'] as String? ?? '',
      accentColorValue: json['accentColorValue'] as int? ?? 0xFF6B4EFF,
      members: rawMembers
          .whereType<Map<String, dynamic>>()
          .map(GroupMember.fromJson)
          .toList(),
      defaultMeetLink: json['defaultMeetLink'] as String?,
    );
  }
}

/// Scheduled virtual classroom session or study meeting.
class ClassMeeting {
  const ClassMeeting({
    required this.id,
    required this.title,
    required this.groupId,
    required this.groupName,
    required this.hostName,
    required this.scheduledAt,
    required this.durationMinutes,
    this.meetLink,
    this.reminderMinutesBefore = 15,
    this.reminderEnabled = true,
  });

  final String id;
  final String title;
  final String groupId;
  final String groupName;
  final String hostName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String? meetLink;
  final int reminderMinutesBefore;
  final bool reminderEnabled;

  DateTime get endsAt => scheduledAt.add(Duration(minutes: durationMinutes));

  bool isLiveAt(DateTime now) =>
      !now.isBefore(scheduledAt.subtract(const Duration(minutes: 10))) &&
      now.isBefore(endsAt);

  bool isUpcomingAt(DateTime now) => endsAt.isAfter(now);

  bool isReminderDueAt(DateTime now) {
    if (!reminderEnabled || reminderMinutesBefore <= 0) return false;
    final reminderWindowStart =
        scheduledAt.subtract(Duration(minutes: reminderMinutesBefore));
    return !now.isBefore(reminderWindowStart) && now.isBefore(endsAt);
  }

  bool get hasMeetLink => meetLink != null && meetLink!.trim().isNotEmpty;

  ClassMeeting copyWith({
    String? id,
    String? title,
    String? groupId,
    String? groupName,
    String? hostName,
    DateTime? scheduledAt,
    int? durationMinutes,
    String? meetLink,
    int? reminderMinutesBefore,
    bool? reminderEnabled,
  }) {
    return ClassMeeting(
      id: id ?? this.id,
      title: title ?? this.title,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      hostName: hostName ?? this.hostName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      meetLink: meetLink ?? this.meetLink,
      reminderMinutesBefore:
          reminderMinutesBefore ?? this.reminderMinutesBefore,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'groupId': groupId,
        'groupName': groupName,
        'hostName': hostName,
        'scheduledAt': scheduledAt.toIso8601String(),
        'durationMinutes': durationMinutes,
        'meetLink': meetLink,
        'reminderMinutesBefore': reminderMinutesBefore,
        'reminderEnabled': reminderEnabled,
      };

  factory ClassMeeting.fromJson(Map<String, dynamic> json) {
    return ClassMeeting(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Class Session',
      groupId: json['groupId'] as String? ?? '',
      groupName: json['groupName'] as String? ?? 'General',
      hostName: json['hostName'] as String? ?? 'Lecturer',
      scheduledAt: DateTime.tryParse(json['scheduledAt'] as String? ?? '') ??
          DateTime.now(),
      durationMinutes: json['durationMinutes'] as int? ?? 60,
      meetLink: json['meetLink'] as String?,
      reminderMinutesBefore: json['reminderMinutesBefore'] as int? ?? 15,
      reminderEnabled: json['reminderEnabled'] as bool? ?? true,
    );
  }
}

/// Participant displayed inside a classroom session.
class ClassroomParticipant {
  const ClassroomParticipant({
    required this.id,
    required this.name,
    required this.role,
    this.isLocalUser = false,
    this.isMicMuted = true,
    this.isCameraOn = false,
    this.isHandRaised = false,
    this.canUnmute = true,
    this.hasRemoteMedia = false,
  });

  final String id;
  final String name;
  final UserRole role;
  final bool isLocalUser;
  final bool isMicMuted;
  final bool isCameraOn;
  final bool isHandRaised;
  final bool canUnmute;
  final bool hasRemoteMedia;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  ClassroomParticipant copyWith({
    String? id,
    String? name,
    UserRole? role,
    bool? isLocalUser,
    bool? isMicMuted,
    bool? isCameraOn,
    bool? isHandRaised,
    bool? canUnmute,
    bool? hasRemoteMedia,
  }) {
    return ClassroomParticipant(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      isLocalUser: isLocalUser ?? this.isLocalUser,
      isMicMuted: isMicMuted ?? this.isMicMuted,
      isCameraOn: isCameraOn ?? this.isCameraOn,
      isHandRaised: isHandRaised ?? this.isHandRaised,
      canUnmute: canUnmute ?? this.canUnmute,
      hasRemoteMedia: hasRemoteMedia ?? this.hasRemoteMedia,
    );
  }
}

/// Lecture slide displayed in the presentation area.
class LectureSlide {
  const LectureSlide({
    required this.title,
    required this.bulletPoints,
    this.footerNote,
  });

  final String title;
  final List<String> bulletPoints;
  final String? footerNote;
}

/// Freehand stroke drawn on the classroom whiteboard.
class WhiteboardStroke {
  const WhiteboardStroke({
    required this.points,
    required this.color,
    required this.strokeWidth,
  });

  final List<Offset> points;
  final Color color;
  final double strokeWidth;

  WhiteboardStroke copyWith({List<Offset>? points}) {
    return WhiteboardStroke(
      points: points ?? this.points,
      color: color,
      strokeWidth: strokeWidth,
    );
  }
}

/// Available audio output route detected by WebRTC/OS.
class AudioOutputDevice {
  const AudioOutputDevice({
    required this.deviceId,
    required this.label,
  });

  final String deviceId;
  final String label;
}

/// Permission state snapshot for camera and microphone.
class MediaPermissionSnapshot {
  const MediaPermissionSnapshot({
    required this.cameraGranted,
    required this.microphoneGranted,
    this.cameraPermanentlyDenied = false,
    this.microphonePermanentlyDenied = false,
    this.note,
  });

  final bool cameraGranted;
  final bool microphoneGranted;
  final bool cameraPermanentlyDenied;
  final bool microphonePermanentlyDenied;
  final String? note;

  bool get allGranted => cameraGranted && microphoneGranted;
  bool get anyPermanentlyDenied =>
      cameraPermanentlyDenied || microphonePermanentlyDenied;
}
