import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import 'storage_service.dart';

/// Central application store for user profile, groups, meetings, and reminders.
class NexoraStore extends ChangeNotifier {
  NexoraStore({
    StorageService? storage,
    bool seedInitialData = true,
  }) : _storage = storage {
    if (seedInitialData) {
      _seedDefaults();
    }
  }

  final StorageService? _storage;
  bool _initialized = false;

  late UserProfile _profile;
  List<StudyGroup> _groups = [];
  List<ClassMeeting> _meetings = [];

  bool get isInitialized => _initialized;
  UserProfile get profile => _profile;
  List<StudyGroup> get groups => List.unmodifiable(_groups);
  List<ClassMeeting> get meetings {
    final sorted = List<ClassMeeting>.from(_meetings)
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return List.unmodifiable(sorted);
  }

  List<ClassMeeting> upcomingMeetings({DateTime? now}) {
    final reference = now ?? DateTime.now();
    return meetings.where((m) => m.isUpcomingAt(reference)).toList();
  }

  List<ClassMeeting> dueReminderMeetings({DateTime? now}) {
    final reference = now ?? DateTime.now();
    return meetings.where((m) => m.isReminderDueAt(reference)).toList();
  }

  ClassMeeting? nextMeetingForGroup(String groupId, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    for (final meeting in meetings) {
      if (meeting.groupId == groupId && meeting.isUpcomingAt(reference)) {
        return meeting;
      }
    }
    return null;
  }

  StudyGroup? groupById(String groupId) {
    for (final group in _groups) {
      if (group.id == groupId) return group;
    }
    return null;
  }

  /// Loads persisted data if available; keeps seeded data on first launch.
  Future<void> initialize() async {
    if (_initialized) return;
    final saved = await _storage?.load();
    if (saved != null) {
      try {
        final profileJson = saved['profile'];
        if (profileJson is Map<String, dynamic>) {
          _profile = UserProfile.fromJson(profileJson);
        }
        final groupsJson = saved['groups'];
        if (groupsJson is List<dynamic> && groupsJson.isNotEmpty) {
          _groups = groupsJson
              .whereType<Map<String, dynamic>>()
              .map(StudyGroup.fromJson)
              .toList();
        }
        final meetingsJson = saved['meetings'];
        if (meetingsJson is List<dynamic> && meetingsJson.isNotEmpty) {
          _meetings = meetingsJson
              .whereType<Map<String, dynamic>>()
              .map(ClassMeeting.fromJson)
              .toList();
        }
      } catch (_) {
        // Keep seeded defaults if saved JSON is malformed.
      }
    }
    _initialized = true;
    notifyListeners();
  }

  void _seedDefaults() {
    final now = DateTime.now();
    _profile = const UserProfile(
      id: 'local_user',
      name: 'Ifeoma Goodness',
      email: 'ifeoma.goodness@nexora.edu',
      department: 'Computer Science',
      role: UserRole.lecturer,
      preferSpeakerphone: true,
    );

    _groups = [
      const StudyGroup(
        id: 'grp_csc401',
        name: 'Distributed Systems Lab',
        courseCode: 'CSC 401',
        description:
            'Weekly systems architecture lectures, consensus protocols, and live lab walkthroughs.',
        accentColorValue: 0xFF6B4EFF,
        defaultMeetLink: 'https://meet.google.com/nex-dist-401',
        members: [
          GroupMember(
            id: 'm_1',
            name: 'Dr. Adebayo Cole',
            email: 'adebayo.cole@nexora.edu',
            role: UserRole.lecturer,
          ),
          GroupMember(
            id: 'm_2',
            name: 'Ifeoma Goodness',
            email: 'ifeoma.goodness@nexora.edu',
            role: UserRole.student,
          ),
          GroupMember(
            id: 'm_3',
            name: 'Chinedu Okafor',
            email: 'chinedu.o@nexora.edu',
            role: UserRole.student,
          ),
          GroupMember(
            id: 'm_4',
            name: 'Zainab Bello',
            email: 'zainab.b@nexora.edu',
            role: UserRole.student,
          ),
          GroupMember(
            id: 'm_5',
            name: 'Tunde Bakare',
            email: 'tunde.b@nexora.edu',
            role: UserRole.student,
          ),
        ],
      ),
      const StudyGroup(
        id: 'grp_sen304',
        name: 'Software Architecture & Design',
        courseCode: 'SEN 304',
        description:
            'Design patterns, state management, and real-time collaborative systems.',
        accentColorValue: 0xFF38BDF8,
        defaultMeetLink: 'https://meet.google.com/nex-arch-304',
        members: [
          GroupMember(
            id: 'm_6',
            name: 'Prof. Miriam Eze',
            email: 'miriam.eze@nexora.edu',
            role: UserRole.lecturer,
          ),
          GroupMember(
            id: 'm_7',
            name: 'Daniel Nwosu',
            email: 'daniel.n@nexora.edu',
            role: UserRole.student,
          ),
          GroupMember(
            id: 'm_8',
            name: 'Grace Adeyemi',
            email: 'grace.a@nexora.edu',
            role: UserRole.student,
          ),
          GroupMember(
            id: 'm_9',
            name: 'Samuel Musa',
            email: 'samuel.m@nexora.edu',
            role: UserRole.student,
          ),
        ],
      ),
      const StudyGroup(
        id: 'grp_ai205',
        name: 'Mobile & Edge AI Seminar',
        courseCode: 'CSC 318',
        description:
            'Peer project reviews, model quantization, and Android/Windows deployment.',
        accentColorValue: 0xFF22C55E,
        defaultMeetLink: 'https://meet.google.com/nex-edge-318',
        members: [
          GroupMember(
            id: 'm_10',
            name: 'Dr. Kemi Alabi',
            email: 'kemi.alabi@nexora.edu',
            role: UserRole.lecturer,
          ),
          GroupMember(
            id: 'm_11',
            name: 'Victor Mensah',
            email: 'victor.m@nexora.edu',
            role: UserRole.student,
          ),
          GroupMember(
            id: 'm_12',
            name: 'Amara Obi',
            email: 'amara.o@nexora.edu',
            role: UserRole.student,
          ),
        ],
      ),
    ];

    _meetings = [
      ClassMeeting(
        id: 'mtg_1',
        title: 'Raft Consensus & Fault Tolerance',
        groupId: 'grp_csc401',
        groupName: 'Distributed Systems Lab',
        hostName: 'Dr. Adebayo Cole',
        scheduledAt: now.add(const Duration(minutes: 12)),
        durationMinutes: 60,
        meetLink: 'https://meet.google.com/nex-dist-401',
        reminderMinutesBefore: 15,
        reminderEnabled: true,
      ),
      ClassMeeting(
        id: 'mtg_2',
        title: 'Clean Architecture Review Workshop',
        groupId: 'grp_sen304',
        groupName: 'Software Architecture & Design',
        hostName: 'Prof. Miriam Eze',
        scheduledAt: now.add(const Duration(hours: 3)),
        durationMinutes: 45,
        meetLink: 'https://meet.google.com/nex-arch-304',
        reminderMinutesBefore: 30,
        reminderEnabled: true,
      ),
      ClassMeeting(
        id: 'mtg_3',
        title: 'Project Defense Rehearsal',
        groupId: 'grp_ai205',
        groupName: 'Mobile & Edge AI Seminar',
        hostName: 'Dr. Kemi Alabi',
        scheduledAt: now.add(const Duration(days: 1, hours: 1)),
        durationMinutes: 90,
        meetLink: 'https://meet.google.com/nex-edge-318',
        reminderMinutesBefore: 60,
        reminderEnabled: true,
      ),
    ];
  }

  Future<void> _persist() async {
    await _storage?.save({
      'profile': _profile.toJson(),
      'groups': _groups.map((g) => g.toJson()).toList(),
      'meetings': _meetings.map((m) => m.toJson()).toList(),
    });
  }

  void updateProfile({
    String? name,
    String? email,
    String? department,
    UserRole? role,
    bool? preferSpeakerphone,
  }) {
    _profile = _profile.copyWith(
      name: name,
      email: email,
      department: department,
      role: role,
      preferSpeakerphone: preferSpeakerphone,
    );
    notifyListeners();
    _persist();
  }

  StudyGroup createGroup({
    required String name,
    required String courseCode,
    required String description,
    required int accentColorValue,
    String? defaultMeetLink,
    List<GroupMember> initialMembers = const [],
  }) {
    final id = 'grp_${DateTime.now().microsecondsSinceEpoch}';
    final members = <GroupMember>[
      GroupMember(
        id: 'm_host_$id',
        name: _profile.name,
        email: _profile.email,
        role: _profile.role,
      ),
      ...initialMembers,
    ];
    final created = StudyGroup(
      id: id,
      name: name.trim(),
      courseCode: courseCode.trim().isEmpty ? 'NEX 101' : courseCode.trim(),
      description: description.trim(),
      accentColorValue: accentColorValue,
      members: members,
      defaultMeetLink: defaultMeetLink?.trim().isEmpty ?? true
          ? null
          : defaultMeetLink!.trim(),
    );
    _groups = [created, ..._groups];
    notifyListeners();
    _persist();
    return created;
  }

  void addMemberToGroup({
    required String groupId,
    required String name,
    required String email,
    required UserRole role,
  }) {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final newMember = GroupMember(
      id: 'm_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      email: email.trim(),
      role: role,
    );
    _groups = [
      ..._groups.sublist(0, index),
      group.copyWith(members: [...group.members, newMember]),
      ..._groups.sublist(index + 1),
    ];
    notifyListeners();
    _persist();
  }

  void removeMemberFromGroup({
    required String groupId,
    required String memberId,
  }) {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index == -1) return;
    final group = _groups[index];
    final updated = group.members.where((m) => m.id != memberId).toList();
    _groups = [
      ..._groups.sublist(0, index),
      group.copyWith(members: updated),
      ..._groups.sublist(index + 1),
    ];
    notifyListeners();
    _persist();
  }

  ClassMeeting scheduleMeeting({
    required String title,
    required StudyGroup group,
    required DateTime scheduledAt,
    required int durationMinutes,
    String? meetLink,
    int reminderMinutesBefore = 15,
    bool reminderEnabled = true,
  }) {
    final normalizedLink = meetLink?.trim();
    final created = ClassMeeting(
      id: 'mtg_${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      groupId: group.id,
      groupName: group.name,
      hostName: _profile.name,
      scheduledAt: scheduledAt,
      durationMinutes: durationMinutes,
      meetLink: (normalizedLink == null || normalizedLink.isEmpty)
          ? group.defaultMeetLink
          : normalizedLink,
      reminderMinutesBefore: reminderMinutesBefore,
      reminderEnabled: reminderEnabled,
    );
    _meetings = [..._meetings, created];
    notifyListeners();
    _persist();
    return created;
  }

  void toggleMeetingReminder(String meetingId) {
    final index = _meetings.indexWhere((m) => m.id == meetingId);
    if (index == -1) return;
    final meeting = _meetings[index];
    _meetings = [
      ..._meetings.sublist(0, index),
      meeting.copyWith(reminderEnabled: !meeting.reminderEnabled),
      ..._meetings.sublist(index + 1),
    ];
    notifyListeners();
    _persist();
  }

  void updateMeetingMeetLink(String meetingId, String? meetLink) {
    final index = _meetings.indexWhere((m) => m.id == meetingId);
    if (index == -1) return;
    final meeting = _meetings[index];
    final trimmed = meetLink?.trim();
    _meetings = [
      ..._meetings.sublist(0, index),
      ClassMeeting(
        id: meeting.id,
        title: meeting.title,
        groupId: meeting.groupId,
        groupName: meeting.groupName,
        hostName: meeting.hostName,
        scheduledAt: meeting.scheduledAt,
        durationMinutes: meeting.durationMinutes,
        meetLink: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
        reminderMinutesBefore: meeting.reminderMinutesBefore,
        reminderEnabled: meeting.reminderEnabled,
      ),
      ..._meetings.sublist(index + 1),
    ];
    notifyListeners();
    _persist();
  }
}
