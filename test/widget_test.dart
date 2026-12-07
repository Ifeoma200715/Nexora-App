import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:nexora/main.dart';
import 'package:nexora/models/nexora_models.dart';
import 'package:nexora/screens/classroom_screen.dart';
import 'package:nexora/services/classroom_media_service.dart';
import 'package:nexora/services/classroom_session_controller.dart';
import 'package:nexora/services/meet_launcher.dart';
import 'package:nexora/services/nexora_store.dart';

/// Deterministic fake media service for unit & widget testing without hardware.
class FakeClassroomMediaService implements ClassroomMediaService {
  bool cameraEnabled = true;
  bool micMuted = false;
  bool speakerphoneOn = true;
  bool screenSharing = false;
  int switchCameraCalls = 0;
  String selectedOutputId = 'speaker';

  @override
  RtcSignallingGateway get signallingGateway =>
      const UnconfiguredSignallingGateway();

  @override
  bool get hasLocalVideoStream => cameraEnabled;

  @override
  bool get hasScreenShareStream => screenSharing;

  @override
  bool get canSwitchCamera => true;

  @override
  bool get supportsSpeakerphoneToggle => true;

  @override
  String? get activeCameraLabel => 'Front Test Camera';

  @override
  String? get lastError => null;

  @override
  Future<MediaPermissionSnapshot> checkPermissions() async {
    return const MediaPermissionSnapshot(
      cameraGranted: true,
      microphoneGranted: true,
    );
  }

  @override
  Future<MediaPermissionSnapshot> requestPermissions() => checkPermissions();

  @override
  Future<bool> openDeviceAppSettings() async => true;

  @override
  Future<void> initializeRenderers() async {}

  @override
  Future<bool> startLocalMedia({
    required bool enableVideo,
    required bool enableAudio,
    required bool preferSpeakerphone,
  }) async {
    cameraEnabled = enableVideo;
    micMuted = !enableAudio;
    speakerphoneOn = preferSpeakerphone;
    return true;
  }

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    cameraEnabled = enabled;
  }

  @override
  Future<void> setMicrophoneMuted(bool muted) async {
    micMuted = muted;
  }

  @override
  Future<bool> switchCamera() async {
    switchCameraCalls++;
    return true;
  }

  @override
  Future<List<AudioOutputDevice>> listAudioOutputDevices() async {
    return const [
      AudioOutputDevice(deviceId: 'speaker', label: 'Device Speaker'),
      AudioOutputDevice(deviceId: 'bluetooth', label: 'Headset Audio'),
    ];
  }

  @override
  Future<bool> selectAudioOutput(String deviceId) async {
    selectedOutputId = deviceId;
    return true;
  }

  @override
  Future<bool> setSpeakerphoneEnabled(bool enabled) async {
    speakerphoneOn = enabled;
    return true;
  }

  @override
  Future<bool> startScreenShare() async {
    screenSharing = true;
    return true;
  }

  @override
  Future<void> stopScreenShare() async {
    screenSharing = false;
  }

  @override
  Widget buildLocalVideoView({
    bool mirror = true,
    WidgetBuilder? placeholderBuilder,
  }) {
    return const ColoredBox(
      color: Color(0xFF1A2552),
      child: Center(child: Text('Local Video Active')),
    );
  }

  @override
  Widget buildScreenShareView({WidgetBuilder? placeholderBuilder}) {
    return const ColoredBox(
      color: Color(0xFF0E1630),
      child: Center(child: Text('Screen Share Active')),
    );
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('NexoraStore and MeetLauncher', () {
    test('MeetLauncher parses valid Google Meet URLs and codes', () {
      expect(
        MeetLauncher.parseMeetUri('https://meet.google.com/abc-defg-hij')
            ?.toString(),
        'https://meet.google.com/abc-defg-hij',
      );
      expect(
        MeetLauncher.parseMeetUri('meet.google.com/abc-defg-hij')?.toString(),
        'https://meet.google.com/abc-defg-hij',
      );
      expect(
        MeetLauncher.parseMeetUri('abc-defg-hij')?.toString(),
        'https://meet.google.com/abc-defg-hij',
      );
      expect(MeetLauncher.parseMeetUri(''), isNull);
    });

    test('createGroup, addMember, and scheduleMeeting update store state', () {
      final store = NexoraStore();
      final initialCount = store.groups.length;

      final created = store.createGroup(
        name: 'Capstone Project Group',
        courseCode: 'CSC 499',
        description: 'Final year presentation prep',
        accentColorValue: 0xFF6B4EFF,
      );
      expect(store.groups.length, initialCount + 1);
      expect(created.memberCount, 1);

      store.addMemberToGroup(
        groupId: created.id,
        name: 'Ada Lovelace',
        email: 'ada@nexora.edu',
        role: UserRole.student,
      );
      expect(store.groupById(created.id)?.memberCount, 2);

      final meeting = store.scheduleMeeting(
        title: 'Demo Walkthrough',
        group: created,
        scheduledAt: DateTime.now().add(const Duration(minutes: 10)),
        durationMinutes: 45,
        meetLink: 'https://meet.google.com/nex-demo-499',
        reminderMinutesBefore: 15,
      );
      expect(store.upcomingMeetings().any((m) => m.id == meeting.id), isTrue);
      expect(
        store.dueReminderMeetings().any((m) => m.id == meeting.id),
        isTrue,
      );
    });
  });

  group('ClassroomSessionController intelligent behaviour', () {
    test(
      'typing explanation focuses stage without changing speech or camera',
      () async {
        final media = FakeClassroomMediaService();
        const user = UserProfile(
          id: 'lec_1',
          name: 'Dr. Cole',
          email: 'cole@nexora.edu',
          department: 'CS',
          role: UserRole.lecturer,
        );
        final meeting = ClassMeeting(
          id: 'm1',
          title: 'Distributed Consensus',
          groupId: 'g1',
          groupName: 'CSC 401',
          hostName: 'Dr. Cole',
          scheduledAt: DateTime.now(),
          durationMinutes: 60,
        );
        final controller = ClassroomSessionController(
          meeting: meeting,
          localUser: user,
          mediaService: media,
          groupMembers: const [
            GroupMember(
              id: 'stu_1',
              name: 'Chinedu',
              email: 'c@nexora.edu',
              role: UserRole.student,
            ),
          ],
        );

        await controller.initializeClassroomMedia();
        await controller.toggleCamera();
        expect(controller.isCameraOn, isFalse);

        // Mute lecturer mic and verify typing does NOT detect speech or re-enable camera.
        await controller.toggleMicrophone();
        expect(controller.isMicMuted, isTrue);
        final speakerBeforeTyping = controller.activeSpeakerId;

        controller.updateTypedExplanation('Paxos phase 1 prepare(n)');

        expect(controller.isStageFocused, isTrue);
        expect(controller.stageMode, PresentationStageMode.whiteboard);
        expect(controller.isLecturerTyping, isTrue);
        expect(controller.activeSpeakerId, speakerBeforeTyping);
        expect(controller.isCameraOn, isFalse);

        controller.dispose();
      },
    );

    test(
      'lecturer speaks -> main stage; lecturer mutes students cleanly',
      () async {
        final media = FakeClassroomMediaService();
        const user = UserProfile(
          id: 'lec_1',
          name: 'Dr. Cole',
          email: 'cole@nexora.edu',
          department: 'CS',
          role: UserRole.lecturer,
        );
        final meeting = ClassMeeting(
          id: 'm1',
          title: 'Architecture Review',
          groupId: 'g1',
          groupName: 'SEN 304',
          hostName: 'Dr. Cole',
          scheduledAt: DateTime.now(),
          durationMinutes: 60,
        );
        final controller = ClassroomSessionController(
          meeting: meeting,
          localUser: user,
          mediaService: media,
          groupMembers: const [
            GroupMember(
              id: 'stu_1',
              name: 'Zainab',
              email: 'z@nexora.edu',
              role: UserRole.student,
            ),
          ],
        );
        await controller.initializeClassroomMedia();

        // Unmute student and set as active speaker.
        await controller.toggleParticipantMuteByLecturer('stu_1');
        controller.setActiveSpeaker('stu_1');
        expect(controller.mainStageParticipant.id, 'stu_1');

        // Lecturer speaks again -> lecturer becomes prominent main view.
        controller.setActiveSpeaker('lec_1');
        expect(controller.mainStageParticipant.id, 'lec_1');

        // Mute all students mutes student mic.
        controller.muteAllStudents();
        expect(
          controller.participants.firstWhere((p) => p.id == 'stu_1').isMicMuted,
          isTrue,
        );

        controller.dispose();
      },
    );
  });

  group('Nexora widget flows', () {
    testWidgets('renders dashboard sections and navigates across all 4 tabs', (
      tester,
    ) async {
      final store = NexoraStore();
      await tester.pumpWidget(
        NexoraApp(
          store: store,
          mediaServiceFactory: FakeClassroomMediaService.new,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Groups'), findsOneWidget);
      expect(find.text('Create Group'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Upcoming Meetings'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Upcoming Meetings'), findsOneWidget);
      expect(find.text('Schedule Meeting'), findsOneWidget);

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Groups'), findsOneWidget);
      expect(find.text('Meetings'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      await tester.tap(find.text('Groups'));
      await tester.pumpAndSettle();
      expect(find.text('Study Groups'), findsOneWidget);

      await tester.tap(find.text('Meetings'));
      await tester.pumpAndSettle();
      expect(find.text('Meetings & Schedule'), findsOneWidget);

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Classroom Role Mode'), findsOneWidget);
    });

    testWidgets('classroom opens with controls, view switch, and whiteboard', (
      tester,
    ) async {
      final meeting = ClassMeeting(
        id: 'mtg_test',
        title: 'Nexora Live Demo',
        groupId: 'grp_1',
        groupName: 'CSC 401',
        hostName: 'Ifeoma Goodness',
        scheduledAt: DateTime.now(),
        durationMinutes: 60,
        meetLink: 'https://meet.google.com/nex-demo-123',
      );
      const profile = UserProfile(
        id: 'u1',
        name: 'Ifeoma Goodness',
        email: 'ifeoma@nexora.edu',
        department: 'Computer Science',
        role: UserRole.lecturer,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ClassroomScreen(
            meeting: meeting,
            localUser: profile,
            mediaService: FakeClassroomMediaService(),
            groupMembers: const [
              GroupMember(
                id: 's1',
                name: 'Chinedu Okafor',
                email: 'c@nexora.edu',
                role: UserRole.student,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nexora Live Demo'), findsOneWidget);
      expect(find.text('Leave Class'), findsOneWidget);
      expect(find.text('Local Video Active'), findsOneWidget);

      // Switch to Gallery view.
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();

      // Open Whiteboard / Presentation stage.
      await tester.tap(find.text('Board / Present'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Whiteboard & Typed Explanation'));
      await tester.pumpAndSettle();

      expect(find.text('Live Explanation & Notes'), findsOneWidget);
    });
  });
}
