import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/classroom_media_service.dart';
import '../services/nexora_store.dart';
import '../theme/nexora_theme.dart';
import '../widgets/common_widgets.dart';

/// Profile, role switching, Android permissions check, and system status screen.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.mediaService,
  });

  final NexoraStore store;
  final ClassroomMediaService mediaService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  MediaPermissionSnapshot? _permissionSnapshot;
  bool _checkingPermissions = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    setState(() => _checkingPermissions = true);
    final snapshot = await widget.mediaService.checkPermissions();
    if (!mounted) return;
    setState(() {
      _permissionSnapshot = snapshot;
      _checkingPermissions = false;
    });
  }

  Future<void> _requestPermissions() async {
    setState(() => _checkingPermissions = true);
    final snapshot = await widget.mediaService.requestPermissions();
    if (!mounted) return;
    setState(() {
      _permissionSnapshot = snapshot;
      _checkingPermissions = false;
    });
  }

  Future<void> _editProfile() async {
    final profile = widget.store.profile;
    final nameController = TextEditingController(text: profile.name);
    final emailController = TextEditingController(text: profile.email);
    final deptController = TextEditingController(text: profile.department);

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: NexoraColors.navySurface,
        title: const Text('Edit Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: deptController,
                decoration: const InputDecoration(labelText: 'Department'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true && nameController.text.trim().isNotEmpty) {
      widget.store.updateProfile(
        name: nameController.text.trim(),
        email: emailController.text.trim(),
        department: deptController.text.trim(),
      );
    }
    nameController.dispose();
    emailController.dispose();
    deptController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.store.profile;
    final perms = _permissionSnapshot;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: NexoraColors.heroGradient,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: NexoraColors.navyCardBorder),
          ),
          child: Row(
            children: [
              NexoraAvatar(initials: profile.initials, radius: 32),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      style: const TextStyle(
                        color: NexoraColors.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.email,
                      style: const TextStyle(
                        color: NexoraColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${profile.department} • ${profile.role.label}',
                      style: const TextStyle(
                        color: NexoraColors.activeSpeakerCyan,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit profile',
                onPressed: _editProfile,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Classroom Role Mode',
                  style: TextStyle(
                    color: NexoraColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Switch between Lecturer (moderation, whiteboard, slides) and Student (view modes, raise hand) for live demonstration.',
                  style: TextStyle(
                    color: NexoraColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: UserRole.values.map((role) {
                    return ChoiceChip(
                      label: Text(role.label),
                      selected: profile.role == role,
                      onSelected: (_) =>
                          widget.store.updateProfile(role: role),
                    );
                  }).toList(),
                ),
                const Divider(height: 24, color: NexoraColors.navyCardBorder),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Default to Speakerphone on Android',
                    style: TextStyle(
                      color: NexoraColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Applies automatically when joining a Nexora classroom.',
                    style: TextStyle(
                      color: NexoraColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: profile.preferSpeakerphone,
                  onChanged: (value) =>
                      widget.store.updateProfile(preferSpeakerphone: value),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Hardware & Permissions',
                      style: TextStyle(
                        color: NexoraColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (_checkingPermissions)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (perms != null) ...[
                  _PermissionRow(
                    icon: Icons.videocam_outlined,
                    label: 'Camera Permission',
                    granted: perms.cameraGranted,
                  ),
                  const SizedBox(height: 8),
                  _PermissionRow(
                    icon: Icons.mic_none_outlined,
                    label: 'Microphone Permission',
                    granted: perms.microphoneGranted,
                  ),
                  if (perms.note != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      perms.note!,
                      style: const TextStyle(
                        color: NexoraColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _requestPermissions,
                      icon: const Icon(Icons.verified_user_outlined, size: 18),
                      label: const Text('Check / Request Access'),
                    ),
                    if (perms?.anyPermanentlyDenied == true)
                      OutlinedButton.icon(
                        onPressed: widget.mediaService.openDeviceAppSettings,
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Open App Settings'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.hub_outlined,
                      size: 18,
                      color: NexoraColors.activeSpeakerCyan,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'WebRTC & Backend Status',
                      style: TextStyle(
                        color: NexoraColors.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.mediaService.signallingGateway.statusLabel,
                  style: const TextStyle(
                    color: NexoraColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Local camera preview, microphone mute/unmute, camera switching, audio output routing, screen capture, whiteboard, and Google Meet links operate directly on this device. Multi-user remote video streams require connecting RtcSignallingGateway to a WebSocket/SFU signalling server.',
                  style: TextStyle(
                    color: NexoraColors.textMuted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.label,
    required this.granted,
  });

  final IconData icon;
  final String label;
  final bool granted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: NexoraColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: NexoraColors.textPrimary,
              fontSize: 13.5,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: (granted
                    ? NexoraColors.liveGreen
                    : NexoraColors.warningAmber)
                .withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            granted ? 'Granted' : 'Needs Access',
            style: TextStyle(
              color: granted
                  ? NexoraColors.liveGreen
                  : NexoraColors.warningAmber,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
