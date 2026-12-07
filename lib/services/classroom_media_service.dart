import 'dart:async';
import 'dart:io';

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/nexora_models.dart';

/// Clearly defined integration point for multi-user WebRTC signalling.
///
/// Implementing this interface with a WebSocket, Firebase, or SFU signalling
/// backend enables remote peer audio/video streams and real-time audio-level
/// stats across multiple devices without changing classroom UI code.
abstract class RtcSignallingGateway {
  bool get isConfigured;
  String get statusLabel;

  Future<void> connectToRoom({
    required String roomId,
    required String participantId,
    required MediaStream? localStream,
  });

  Future<void> disconnect();
}

/// Default placeholder gateway when no remote signalling backend is deployed.
class UnconfiguredSignallingGateway implements RtcSignallingGateway {
  const UnconfiguredSignallingGateway();

  @override
  bool get isConfigured => false;

  @override
  String get statusLabel =>
      'Local WebRTC media active • Remote multi-user calling requires a signalling server';

  @override
  Future<void> connectToRoom({
    required String roomId,
    required String participantId,
    required MediaStream? localStream,
  }) async {
    // Intentionally a no-op until a signalling backend (WebSocket / SFU) is wired here.
  }

  @override
  Future<void> disconnect() async {}
}

/// Abstraction over classroom camera, microphone, audio routing, and screen capture.
///
/// Using an interface allows [WebRtcClassroomMediaService] to operate real device
/// hardware on Android and Windows while keeping widget/unit tests deterministic.
abstract class ClassroomMediaService {
  RtcSignallingGateway get signallingGateway;

  bool get hasLocalVideoStream;
  bool get hasScreenShareStream;
  bool get canSwitchCamera;
  bool get supportsSpeakerphoneToggle;
  String? get activeCameraLabel;
  String? get lastError;

  Future<MediaPermissionSnapshot> checkPermissions();
  Future<MediaPermissionSnapshot> requestPermissions();
  Future<bool> openDeviceAppSettings();

  Future<void> initializeRenderers();
  Future<bool> startLocalMedia({
    required bool enableVideo,
    required bool enableAudio,
    required bool preferSpeakerphone,
  });

  Future<void> setCameraEnabled(bool enabled);
  Future<void> setMicrophoneMuted(bool muted);
  Future<bool> switchCamera();

  Future<List<AudioOutputDevice>> listAudioOutputDevices();
  Future<bool> selectAudioOutput(String deviceId);
  Future<bool> setSpeakerphoneEnabled(bool enabled);

  Future<bool> startScreenShare();
  Future<void> stopScreenShare();

  Widget buildLocalVideoView({
    bool mirror = true,
    WidgetBuilder? placeholderBuilder,
  });

  Widget buildScreenShareView({
    WidgetBuilder? placeholderBuilder,
  });

  Future<void> dispose();
}

/// Real WebRTC-backed media implementation for Android and Windows desktop.
class WebRtcClassroomMediaService implements ClassroomMediaService {
  WebRtcClassroomMediaService({
    RtcSignallingGateway? signallingGateway,
  }) : _signallingGateway =
            signallingGateway ?? const UnconfiguredSignallingGateway();

  final RtcSignallingGateway _signallingGateway;

  RTCVideoRenderer? _localRenderer;
  RTCVideoRenderer? _screenRenderer;
  MediaStream? _localStream;
  MediaStream? _screenStream;

  List<MediaDeviceInfo> _cameras = const [];
  int _activeCameraIndex = 0;
  bool _isFrontCamera = true;
  bool _renderersInitialized = false;
  bool _disposed = false;
  String? _lastError;

  @override
  RtcSignallingGateway get signallingGateway => _signallingGateway;

  @override
  bool get hasLocalVideoStream =>
      _localStream != null && _localStream!.getVideoTracks().isNotEmpty;

  @override
  bool get hasScreenShareStream =>
      _screenStream != null && _screenStream!.getVideoTracks().isNotEmpty;

  @override
  bool get canSwitchCamera {
    if (_cameras.length > 1) return true;
    return Platform.isAndroid && hasLocalVideoStream;
  }

  @override
  bool get supportsSpeakerphoneToggle => Platform.isAndroid;

  @override
  String? get activeCameraLabel {
    if (_cameras.isNotEmpty && _activeCameraIndex < _cameras.length) {
      final label = _cameras[_activeCameraIndex].label;
      if (label.isNotEmpty) return label;
    }
    if (!hasLocalVideoStream) return null;
    if (Platform.isAndroid) {
      return _isFrontCamera ? 'Front Camera' : 'Rear Camera';
    }
    return 'Default Camera';
  }

  @override
  String? get lastError => _lastError;

  @override
  Future<MediaPermissionSnapshot> checkPermissions() async {
    if (!Platform.isAndroid) {
      return const MediaPermissionSnapshot(
        cameraGranted: true,
        microphoneGranted: true,
        note: 'Windows manages camera & microphone access via system settings.',
      );
    }
    try {
      final cam = await Permission.camera.status;
      final mic = await Permission.microphone.status;
      return MediaPermissionSnapshot(
        cameraGranted: cam.isGranted,
        microphoneGranted: mic.isGranted,
        cameraPermanentlyDenied: cam.isPermanentlyDenied,
        microphonePermanentlyDenied: mic.isPermanentlyDenied,
      );
    } catch (e) {
      return MediaPermissionSnapshot(
        cameraGranted: false,
        microphoneGranted: false,
        note: 'Unable to query Android permissions: $e',
      );
    }
  }

  @override
  Future<MediaPermissionSnapshot> requestPermissions() async {
    if (!Platform.isAndroid) {
      return const MediaPermissionSnapshot(
        cameraGranted: true,
        microphoneGranted: true,
        note: 'Windows prompts automatically when camera/microphone starts.',
      );
    }
    try {
      final results = await [
        Permission.camera,
        Permission.microphone,
      ].request();
      final cam = results[Permission.camera] ?? PermissionStatus.denied;
      final mic = results[Permission.microphone] ?? PermissionStatus.denied;
      return MediaPermissionSnapshot(
        cameraGranted: cam.isGranted,
        microphoneGranted: mic.isGranted,
        cameraPermanentlyDenied: cam.isPermanentlyDenied,
        microphonePermanentlyDenied: mic.isPermanentlyDenied,
      );
    } catch (e) {
      return MediaPermissionSnapshot(
        cameraGranted: false,
        microphoneGranted: false,
        note: 'Failed to request permissions: $e',
      );
    }
  }

  @override
  Future<bool> openDeviceAppSettings() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> initializeRenderers() async {
    if (_disposed || _renderersInitialized) return;
    _localRenderer = RTCVideoRenderer();
    _screenRenderer = RTCVideoRenderer();
    await _localRenderer!.initialize();
    await _screenRenderer!.initialize();
    _renderersInitialized = true;
  }

  @override
  Future<bool> startLocalMedia({
    required bool enableVideo,
    required bool enableAudio,
    required bool preferSpeakerphone,
  }) async {
    if (_disposed) return false;
    _lastError = null;
    await initializeRenderers();

    if (!enableVideo && !enableAudio) {
      return true;
    }

    if (Platform.isAndroid) {
      final perms = await requestPermissions();
      if (!perms.cameraGranted && !perms.microphoneGranted) {
        _lastError =
            'Camera and microphone permissions were denied. Grant access in settings to enable live local media.';
        return false;
      }
      enableVideo = enableVideo && perms.cameraGranted;
      enableAudio = enableAudio && perms.microphoneGranted;
      if (!enableVideo && !enableAudio) {
        _lastError = 'Required hardware permissions are not granted.';
        return false;
      }
    }

    try {
      if (Platform.isAndroid) {
        await Helper.setAndroidAudioConfiguration(
          AndroidAudioConfiguration(
            manageAudioFocus: true,
            androidAudioMode: AndroidAudioMode.inCommunication,
            androidAudioStreamType: AndroidAudioStreamType.voiceCall,
            androidAudioAttributesUsageType:
                AndroidAudioAttributesUsageType.voiceCommunication,
            androidAudioAttributesContentType:
                AndroidAudioAttributesContentType.speech,
            forceHandleAudioRouting: true,
          ),
        );
      }

      final constraints = <String, dynamic>{
        'audio': enableAudio,
        'video': enableVideo
            ? <String, dynamic>{
                'facingMode': 'user',
                'width': {'ideal': 1280},
                'height': {'ideal': 720},
                'frameRate': {'ideal': 24},
              }
            : false,
      };

      _localStream = await navigator.mediaDevices.getUserMedia(constraints);
      if (_localRenderer != null && !_disposed) {
        await _localRenderer!.setSrcObject(stream: _localStream);
      }

      await _refreshCameraList();

      if (Platform.isAndroid) {
        await setSpeakerphoneEnabled(preferSpeakerphone);
      }

      return true;
    } catch (e) {
      // Fallback: try audio-only if camera acquisition failed (e.g., Windows VM without webcam).
      if (enableVideo && enableAudio) {
        try {
          _localStream = await navigator.mediaDevices.getUserMedia({
            'audio': true,
            'video': false,
          });
          _lastError = 'Camera unavailable ($e). Running microphone audio only.';
          return true;
        } catch (audioError) {
          _lastError = 'No camera or microphone hardware available: $audioError';
          return false;
        }
      }
      _lastError = 'Could not open local camera/microphone: $e';
      return false;
    }
  }

  Future<void> _refreshCameraList() async {
    try {
      _cameras = await Helper.cameras;
      if (_cameras.isNotEmpty) {
        final frontIdx = _cameras.indexWhere(
          (c) => c.label.toLowerCase().contains('front'),
        );
        _activeCameraIndex = frontIdx >= 0 ? frontIdx : 0;
      }
    } catch (_) {
      _cameras = const [];
    }
  }

  @override
  Future<void> setCameraEnabled(bool enabled) async {
    if (_disposed) return;
    if (enabled && (_localStream == null || _localStream!.getVideoTracks().isEmpty)) {
      await startLocalMedia(
        enableVideo: true,
        enableAudio: true,
        preferSpeakerphone: true,
      );
      return;
    }
    final tracks = _localStream?.getVideoTracks() ?? const [];
    for (final track in tracks) {
      track.enabled = enabled;
    }
  }

  @override
  Future<void> setMicrophoneMuted(bool muted) async {
    if (_disposed) return;
    final tracks = _localStream?.getAudioTracks() ?? const [];
    for (final track in tracks) {
      try {
        await Helper.setMicrophoneMute(muted, track);
      } catch (_) {
        track.enabled = !muted;
      }
    }
  }

  @override
  Future<bool> switchCamera() async {
    if (_disposed || _localStream == null) return false;
    final videoTracks = _localStream!.getVideoTracks();
    if (videoTracks.isEmpty) return false;

    try {
      if (Platform.isAndroid) {
        final switched = await Helper.switchCamera(videoTracks.first);
        if (switched) {
          _isFrontCamera = !_isFrontCamera;
          if (_cameras.length > 1) {
            _activeCameraIndex = (_activeCameraIndex + 1) % _cameras.length;
          }
        }
        return switched;
      }

      // Windows desktop: enumerate videoinput devices and replace video track.
      await _refreshCameraList();
      if (_cameras.length <= 1) return false;

      final nextIndex = (_activeCameraIndex + 1) % _cameras.length;
      final nextDevice = _cameras[nextIndex];
      final newStream = await Helper.openCamera({
        'audio': false,
        'video': {'deviceId': nextDevice.deviceId},
      });
      final newTrack = newStream.getVideoTracks().firstOrNull;
      if (newTrack == null) {
        await newStream.dispose();
        return false;
      }

      for (final oldTrack in List<MediaStreamTrack>.from(videoTracks)) {
        await oldTrack.stop();
        await _localStream!.removeTrack(oldTrack);
      }
      await _localStream!.addTrack(newTrack);
      if (_localRenderer != null && !_disposed) {
        await _localRenderer!.setSrcObject(stream: _localStream);
      }
      _activeCameraIndex = nextIndex;
      return true;
    } catch (e) {
      _lastError = 'Camera switch failed: $e';
      return false;
    }
  }

  @override
  Future<List<AudioOutputDevice>> listAudioOutputDevices() async {
    try {
      final devices = await Helper.audiooutputs;
      return devices
          .map(
            (d) => AudioOutputDevice(
              deviceId: d.deviceId,
              label: d.label.isNotEmpty ? d.label : 'Audio Output (${d.deviceId})',
            ),
          )
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<bool> selectAudioOutput(String deviceId) async {
    try {
      await Helper.selectAudioOutput(deviceId);
      return true;
    } catch (e) {
      _lastError = 'Could not switch audio output: $e';
      return false;
    }
  }

  @override
  Future<bool> setSpeakerphoneEnabled(bool enabled) async {
    if (!Platform.isAndroid) return false;
    try {
      await Helper.setSpeakerphoneOn(enabled);
      return true;
    } catch (e) {
      _lastError = 'Could not toggle speakerphone: $e';
      return false;
    }
  }

  @override
  Future<bool> startScreenShare() async {
    if (_disposed) return false;
    await initializeRenderers();
    try {
      if (Platform.isAndroid) {
        final granted = await Helper.requestCapturePermission();
        if (!granted) {
          _lastError = 'Screen capture permission was not granted.';
          return false;
        }
      }
      _screenStream = await navigator.mediaDevices.getDisplayMedia({
        'video': true,
        'audio': false,
      });
      if (_screenRenderer != null && !_disposed) {
        await _screenRenderer!.setSrcObject(stream: _screenStream);
      }
      return true;
    } catch (e) {
      _lastError = 'Screen share unavailable on this device: $e';
      return false;
    }
  }

  @override
  Future<void> stopScreenShare() async {
    final stream = _screenStream;
    _screenStream = null;
    if (_screenRenderer != null && !_disposed) {
      try {
        await _screenRenderer!.setSrcObject(stream: null);
      } catch (_) {}
    }
    if (stream != null) {
      for (final track in stream.getTracks()) {
        try {
          await track.stop();
        } catch (_) {}
      }
      try {
        await stream.dispose();
      } catch (_) {}
    }
  }

  @override
  Widget buildLocalVideoView({
    bool mirror = true,
    WidgetBuilder? placeholderBuilder,
  }) {
    final renderer = _localRenderer;
    if (renderer == null || !hasLocalVideoStream) {
      return Builder(
        builder: (context) =>
            placeholderBuilder?.call(context) ?? const SizedBox.shrink(),
      );
    }
    return RTCVideoView(
      renderer,
      mirror: mirror && _isFrontCamera,
      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
      placeholderBuilder: placeholderBuilder,
    );
  }

  @override
  Widget buildScreenShareView({WidgetBuilder? placeholderBuilder}) {
    final renderer = _screenRenderer;
    if (renderer == null || !hasScreenShareStream) {
      return Builder(
        builder: (context) =>
            placeholderBuilder?.call(context) ?? const SizedBox.shrink(),
      );
    }
    return RTCVideoView(
      renderer,
      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitContain,
      placeholderBuilder: placeholderBuilder,
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stopScreenShare();

    final stream = _localStream;
    _localStream = null;
    if (stream != null) {
      for (final track in stream.getTracks()) {
        try {
          await track.stop();
        } catch (_) {}
      }
      try {
        await stream.dispose();
      } catch (_) {}
    }

    if (Platform.isAndroid) {
      try {
        await Helper.clearAndroidCommunicationDevice();
      } catch (_) {}
    }

    try {
      await _localRenderer?.dispose();
    } catch (_) {}
    try {
      await _screenRenderer?.dispose();
    } catch (_) {}
    _localRenderer = null;
    _screenRenderer = null;
    await _signallingGateway.disconnect();
  }
}
