import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import 'classroom_media_service.dart';

/// Layout modes available to participants in the virtual classroom.
enum ClassroomViewMode {
  speaker,
  gallery,
}

/// Active mode for the collaborative presentation/whiteboard area.
enum PresentationStageMode {
  none,
  whiteboard,
  slides,
  screenShare,
}

/// Manages classroom state, media hardware actions, lecturer moderation, and
/// intelligent layout rules (active speaker highlight, lecturer auto-focus,
/// and non-disruptive presentation/whiteboard expansion).
class ClassroomSessionController extends ChangeNotifier {
  ClassroomSessionController({
    required this.meeting,
    required this.localUser,
    required ClassroomMediaService mediaService,
    List<GroupMember> groupMembers = const [],
  }) : _mediaService = mediaService {
    _buildParticipants(groupMembers);
    _seedLectureSlides();
  }

  final ClassMeeting meeting;
  final UserProfile localUser;
  final ClassroomMediaService _mediaService;

  ClassroomMediaService get mediaService => _mediaService;

  // Media and permission state
  bool _isInitializingMedia = false;
  bool _isCameraOn = true;
  bool _isMicMuted = false;
  bool _isSpeakerphoneOn = true;
  bool _hasHardwareVideo = false;
  String? _statusMessage;
  MediaPermissionSnapshot _permissions = const MediaPermissionSnapshot(
    cameraGranted: false,
    microphoneGranted: false,
  );
  List<AudioOutputDevice> _audioOutputs = const [];
  String? _selectedAudioOutputId;

  // Intelligent classroom layout & speaker state
  ClassroomViewMode _viewMode = ClassroomViewMode.speaker;
  String? _activeSpeakerId;
  String? _pinnedParticipantId;
  bool _isStageFocused = false;
  PresentationStageMode _stageMode = PresentationStageMode.none;

  // Whiteboard & typed explanation state (strictly separate from speech/camera)
  final List<WhiteboardStroke> _strokes = [];
  WhiteboardStroke? _activeStroke;
  Color _penColor = const Color(0xFF38BDF8);
  double _penWidth = 3.5;
  String _typedExplanation = '';
  bool _isLecturerTyping = false;

  // Lecture slides state
  late List<LectureSlide> _slides;
  int _currentSlideIndex = 0;

  // Participant roster
  late List<ClassroomParticipant> _participants;

  // Getters
  bool get isInitializingMedia => _isInitializingMedia;
  bool get isCameraOn => _isCameraOn;
  bool get isMicMuted => _isMicMuted;
  bool get isSpeakerphoneOn => _isSpeakerphoneOn;
  bool get hasHardwareVideo => _hasHardwareVideo;
  String? get statusMessage => _statusMessage;
  MediaPermissionSnapshot get permissions => _permissions;
  List<AudioOutputDevice> get audioOutputs => List.unmodifiable(_audioOutputs);
  String? get selectedAudioOutputId => _selectedAudioOutputId;

  ClassroomViewMode get viewMode => _viewMode;
  String? get activeSpeakerId => _activeSpeakerId;
  String? get pinnedParticipantId => _pinnedParticipantId;
  bool get isStageFocused => _isStageFocused;
  PresentationStageMode get stageMode => _stageMode;
  bool get hasActivePresentation => _stageMode != PresentationStageMode.none;

  List<WhiteboardStroke> get strokes => List.unmodifiable(_strokes);
  WhiteboardStroke? get activeStroke => _activeStroke;
  Color get penColor => _penColor;
  double get penWidth => _penWidth;
  String get typedExplanation => _typedExplanation;
  bool get isLecturerTyping => _isLecturerTyping;

  List<LectureSlide> get slides => List.unmodifiable(_slides);
  int get currentSlideIndex => _currentSlideIndex;
  LectureSlide get currentSlide => _slides[_currentSlideIndex];

  List<ClassroomParticipant> get participants => List.unmodifiable(_participants);
  bool get isLocalUserLecturer => localUser.role == UserRole.lecturer;

  ClassroomParticipant get localParticipant =>
      _participants.firstWhere((p) => p.isLocalUser);

  ClassroomParticipant get lecturerParticipant => _participants.firstWhere(
        (p) => p.role == UserRole.lecturer,
        orElse: () => _participants.first,
      );

  List<ClassroomParticipant> get studentParticipants =>
      _participants.where((p) => p.role == UserRole.student).toList();

  /// Determines which participant belongs in the primary video slot.
  ///
  /// Rules:
  /// 1. Explicit manual pin takes precedence.
  /// 2. When the lecturer is speaking, lecturer video is always main view.
  /// 3. If a student is the active speaker (and lecturer isn't), highlight them.
  /// 4. Otherwise default to the lecturer prominently.
  ClassroomParticipant get mainStageParticipant {
    if (_pinnedParticipantId != null) {
      final pinned = _participants
          .where((p) => p.id == _pinnedParticipantId)
          .firstOrNull;
      if (pinned != null) return pinned;
    }

    final lecturer = lecturerParticipant;
    if (_activeSpeakerId == lecturer.id) {
      return lecturer;
    }

    if (_activeSpeakerId != null) {
      final speaker = _participants
          .where((p) => p.id == _activeSpeakerId)
          .firstOrNull;
      if (speaker != null) return speaker;
    }

    return lecturer;
  }

  void _buildParticipants(List<GroupMember> groupMembers) {
    _isSpeakerphoneOn = localUser.preferSpeakerphone;
    final list = <ClassroomParticipant>[
      ClassroomParticipant(
        id: localUser.id,
        name: '${localUser.name} (You)',
        role: localUser.role,
        isLocalUser: true,
        isMicMuted: false,
        isCameraOn: true,
        canUnmute: true,
      ),
    ];

    final hasLecturerMember = groupMembers.any(
      (m) => m.role == UserRole.lecturer && m.name != localUser.name,
    );

    if (localUser.role == UserRole.student && !hasLecturerMember) {
      list.add(
        ClassroomParticipant(
          id: 'host_${meeting.id}',
          name: meeting.hostName,
          role: UserRole.lecturer,
          isMicMuted: false,
          isCameraOn: false,
          hasRemoteMedia: false,
        ),
      );
    }

    for (final member in groupMembers) {
      if (member.name == localUser.name) continue;
      // Avoid two lecturers when local user is acting as lecturer.
      final effectiveRole =
          (localUser.role == UserRole.lecturer && member.role == UserRole.lecturer)
              ? UserRole.student
              : member.role;
      list.add(
        ClassroomParticipant(
          id: member.id,
          name: member.name,
          role: effectiveRole,
          isMicMuted: effectiveRole == UserRole.student,
          isCameraOn: false,
          hasRemoteMedia: false,
        ),
      );
    }

    if (list.length == 1) {
      list.addAll(const [
        ClassroomParticipant(
          id: 'peer_1',
          name: 'Chinedu Okafor',
          role: UserRole.student,
          isMicMuted: true,
        ),
        ClassroomParticipant(
          id: 'peer_2',
          name: 'Zainab Bello',
          role: UserRole.student,
          isMicMuted: true,
        ),
      ]);
    }

    _participants = list;
    // Lecturer is initially highlighted as the session host if unmuted.
    _activeSpeakerId = lecturerParticipant.id;
  }

  void _seedLectureSlides() {
    _slides = [
      LectureSlide(
        title: meeting.title,
        bulletPoints: [
          'Course / Group: ${meeting.groupName}',
          'Instructor: ${meeting.hostName}',
          'Live session workspace with slides, whiteboard, and WebRTC local media',
        ],
        footerNote: 'Slide 1 of 3 • Nexora Lecture Deck',
      ),
      const LectureSlide(
        title: 'Core Concepts & Architecture',
        bulletPoints: [
          'Separate local media capture from remote signalling transport',
          'Route active speaker focus dynamically without interrupting audio',
          'Keep presentation & explanation notes synchronized for students',
        ],
        footerNote: 'Slide 2 of 3 • Key Takeaways',
      ),
      const LectureSlide(
        title: 'Interactive Q&A and Group Tasks',
        bulletPoints: [
          'Students can raise hands and unmute when permitted by the lecturer',
          'Use the Whiteboard tab for diagrams or live typed formulas',
          'Fallback Google Meet link remains accessible in the top bar',
        ],
        footerNote: 'Slide 3 of 3 • Discussion',
      ),
    ];
  }

  /// Initializes permissions, camera preview, microphone, and audio routes.
  Future<void> initializeClassroomMedia() async {
    if (_isInitializingMedia) return;
    _isInitializingMedia = true;
    notifyListeners();

    _permissions = await _mediaService.checkPermissions();
    final started = await _mediaService.startLocalMedia(
      enableVideo: _isCameraOn,
      enableAudio: !_isMicMuted,
      preferSpeakerphone: _isSpeakerphoneOn,
    );

    _permissions = await _mediaService.checkPermissions();
    _hasHardwareVideo = _mediaService.hasLocalVideoStream;
    if (!started || !_hasHardwareVideo) {
      _isCameraOn = _hasHardwareVideo;
      _statusMessage = _mediaService.lastError ??
          (!_permissions.allGranted
              ? 'Camera/microphone permission not granted.'
              : 'Camera preview unavailable on this device.');
    } else {
      _statusMessage = null;
    }

    _syncLocalParticipantFlags();
    _audioOutputs = await _mediaService.listAudioOutputDevices();
    if (_audioOutputs.isNotEmpty) {
      _selectedAudioOutputId ??= _audioOutputs.first.deviceId;
    }

    _isInitializingMedia = false;
    notifyListeners();
  }

  void _syncLocalParticipantFlags() {
    final index = _participants.indexWhere((p) => p.isLocalUser);
    if (index == -1) return;
    _participants[index] = _participants[index].copyWith(
      isMicMuted: _isMicMuted,
      isCameraOn: _isCameraOn && _hasHardwareVideo,
    );
  }

  Future<void> retryPermissionsAndMedia() async {
    _permissions = await _mediaService.requestPermissions();
    _isCameraOn = true;
    _isMicMuted = false;
    await initializeClassroomMedia();
  }

  Future<void> toggleCamera() async {
    final next = !_isCameraOn;
    await _mediaService.setCameraEnabled(next);
    _hasHardwareVideo = _mediaService.hasLocalVideoStream;
    _isCameraOn = next && _hasHardwareVideo;
    if (next && !_hasHardwareVideo) {
      _statusMessage =
          _mediaService.lastError ?? 'No camera stream available on this device.';
    } else {
      _statusMessage = null;
    }
    _syncLocalParticipantFlags();
    notifyListeners();
  }

  Future<void> toggleMicrophone() async {
    if (!localParticipant.canUnmute && _isMicMuted) {
      _statusMessage = 'Lecturer has locked student unmuting for now.';
      notifyListeners();
      return;
    }
    final nextMuted = !_isMicMuted;
    await _mediaService.setMicrophoneMuted(nextMuted);
    _isMicMuted = nextMuted;
    if (nextMuted && _activeSpeakerId == localUser.id) {
      _activeSpeakerId =
          lecturerParticipant.isMicMuted ? null : lecturerParticipant.id;
    } else if (!nextMuted && isLocalUserLecturer) {
      _activeSpeakerId = localUser.id;
    }
    _syncLocalParticipantFlags();
    notifyListeners();
  }

  Future<void> switchCamera() async {
    final switched = await _mediaService.switchCamera();
    if (!switched) {
      _statusMessage = _mediaService.lastError ??
          'Only one camera detected on this device.';
    } else {
      _statusMessage =
          'Switched camera (${_mediaService.activeCameraLabel ?? "Active"})';
    }
    notifyListeners();
  }

  Future<void> toggleSpeakerphone() async {
    final next = !_isSpeakerphoneOn;
    final ok = await _mediaService.setSpeakerphoneEnabled(next);
    if (ok) {
      _isSpeakerphoneOn = next;
      _statusMessage = next ? 'Speakerphone enabled' : 'Earpiece / default audio';
    } else {
      _statusMessage = _mediaService.lastError ??
          'Speakerphone toggle is handled by OS audio routing on this platform.';
    }
    notifyListeners();
  }

  Future<void> refreshAudioOutputs() async {
    _audioOutputs = await _mediaService.listAudioOutputDevices();
    notifyListeners();
  }

  Future<void> selectAudioOutputDevice(String deviceId) async {
    final ok = await _mediaService.selectAudioOutput(deviceId);
    if (ok) {
      _selectedAudioOutputId = deviceId;
      final label = _audioOutputs
          .where((d) => d.deviceId == deviceId)
          .map((d) => d.label)
          .firstOrNull;
      _statusMessage = 'Audio routed to ${label ?? deviceId}';
    } else {
      _statusMessage = _mediaService.lastError;
    }
    notifyListeners();
  }

  void setViewMode(ClassroomViewMode mode) {
    if (_viewMode == mode) return;
    _viewMode = mode;
    notifyListeners();
  }

  void togglePinParticipant(String participantId) {
    _pinnedParticipantId =
        _pinnedParticipantId == participantId ? null : participantId;
    notifyListeners();
  }

  /// Updates the active speaker cleanly (e.g. from audio-level detection or
  /// speaker focus). Does NOT alter camera or whiteboard typing state.
  void setActiveSpeaker(String? participantId) {
    if (participantId == null) {
      _activeSpeakerId = null;
      notifyListeners();
      return;
    }
    final participant =
        _participants.where((p) => p.id == participantId).firstOrNull;
    if (participant == null || participant.isMicMuted) return;
    _activeSpeakerId = participantId;
    notifyListeners();
  }

  void toggleLocalHandRaise() {
    final idx = _participants.indexWhere((p) => p.isLocalUser);
    if (idx == -1) return;
    _participants[idx] = _participants[idx].copyWith(
      isHandRaised: !_participants[idx].isHandRaised,
    );
    notifyListeners();
  }

  // Lecturer moderation controls
  Future<void> toggleParticipantMuteByLecturer(String participantId) async {
    if (!isLocalUserLecturer) return;
    final idx = _participants.indexWhere((p) => p.id == participantId);
    if (idx == -1) return;
    final target = _participants[idx];
    if (target.isLocalUser) {
      await toggleMicrophone();
      return;
    }
    final nextMuted = !target.isMicMuted;
    _participants[idx] = target.copyWith(isMicMuted: nextMuted);
    if (nextMuted && _activeSpeakerId == participantId) {
      _activeSpeakerId =
          lecturerParticipant.isMicMuted ? null : lecturerParticipant.id;
    }
    notifyListeners();
  }

  void toggleParticipantUnmutePermission(String participantId) {
    if (!isLocalUserLecturer) return;
    final idx = _participants.indexWhere((p) => p.id == participantId);
    if (idx == -1) return;
    final target = _participants[idx];
    final nextAllowed = !target.canUnmute;
    _participants[idx] = target.copyWith(
      canUnmute: nextAllowed,
      isMicMuted: nextAllowed ? target.isMicMuted : true,
    );
    notifyListeners();
  }

  void muteAllStudents() {
    if (!isLocalUserLecturer) return;
    for (var i = 0; i < _participants.length; i++) {
      final p = _participants[i];
      if (p.role == UserRole.student && !p.isLocalUser) {
        _participants[i] = p.copyWith(isMicMuted: true);
      }
    }
    if (_activeSpeakerId != lecturerParticipant.id) {
      _activeSpeakerId =
          lecturerParticipant.isMicMuted ? null : lecturerParticipant.id;
    }
    _statusMessage = 'All student microphones muted';
    notifyListeners();
  }

  void lowerHand(String participantId) {
    if (!isLocalUserLecturer) return;
    final idx = _participants.indexWhere((p) => p.id == participantId);
    if (idx == -1) return;
    _participants[idx] = _participants[idx].copyWith(isHandRaised: false);
    notifyListeners();
  }

  // Presentation & Whiteboard controls
  // Note: Typing or drawing here NEVER modifies speech detection or camera state.
  Future<void> openPresentationStage(PresentationStageMode mode) async {
    if (mode == PresentationStageMode.screenShare) {
      final started = await _mediaService.startScreenShare();
      if (!started) {
        _statusMessage = _mediaService.lastError ??
            'Screen sharing could not be started on this device.';
        notifyListeners();
        return;
      }
    } else if (_stageMode == PresentationStageMode.screenShare) {
      await _mediaService.stopScreenShare();
    }

    _stageMode = mode;
    _isStageFocused = mode != PresentationStageMode.none;
    notifyListeners();
  }

  Future<void> closePresentationStage() async {
    if (_stageMode == PresentationStageMode.screenShare) {
      await _mediaService.stopScreenShare();
    }
    _stageMode = PresentationStageMode.none;
    _isStageFocused = false;
    _isLecturerTyping = false;
    notifyListeners();
  }

  void setStageFocused(bool focused) {
    _isStageFocused = focused;
    notifyListeners();
  }

  void nextSlide() {
    if (_currentSlideIndex < _slides.length - 1) {
      _currentSlideIndex++;
      notifyListeners();
    }
  }

  void previousSlide() {
    if (_currentSlideIndex > 0) {
      _currentSlideIndex--;
      notifyListeners();
    }
  }

  void setPenColor(Color color) {
    _penColor = color;
    notifyListeners();
  }

  void setPenWidth(double width) {
    _penWidth = width;
    notifyListeners();
  }

  void startStroke(Offset point) {
    if (_stageMode != PresentationStageMode.whiteboard) {
      _stageMode = PresentationStageMode.whiteboard;
      _isStageFocused = true;
    }
    _activeStroke = WhiteboardStroke(
      points: [point],
      color: _penColor,
      strokeWidth: _penWidth,
    );
    notifyListeners();
  }

  void appendStrokePoint(Offset point) {
    if (_activeStroke == null) return;
    _activeStroke = _activeStroke!.copyWith(
      points: [..._activeStroke!.points, point],
    );
    notifyListeners();
  }

  void endStroke() {
    if (_activeStroke == null) return;
    _strokes.add(_activeStroke!);
    _activeStroke = null;
    notifyListeners();
  }

  void undoStroke() {
    if (_strokes.isNotEmpty) {
      _strokes.removeLast();
      notifyListeners();
    }
  }

  void clearWhiteboard() {
    _strokes.clear();
    _activeStroke = null;
    notifyListeners();
  }

  /// Updates typed explanation text and brings the whiteboard/notes area into
  /// focus for students without touching camera or active-speaker state.
  void updateTypedExplanation(String text) {
    _typedExplanation = text;
    final hasText = text.trim().isNotEmpty;
    _isLecturerTyping = hasText;
    if (hasText) {
      if (_stageMode == PresentationStageMode.none) {
        _stageMode = PresentationStageMode.whiteboard;
      }
      _isStageFocused = true;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _mediaService.dispose();
    super.dispose();
  }
}
