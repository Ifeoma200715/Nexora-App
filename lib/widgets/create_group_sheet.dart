import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/meet_launcher.dart';
import '../services/nexora_store.dart';
import '../theme/nexora_theme.dart';

/// Opens a modal sheet to create a new study group.
Future<StudyGroup?> showCreateGroupSheet(
  BuildContext context,
  NexoraStore store,
) {
  return showModalBottomSheet<StudyGroup>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NexoraColors.navySurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _CreateGroupSheet(store: store),
  );
}

class _CreateGroupSheet extends StatefulWidget {
  const _CreateGroupSheet({required this.store});

  final NexoraStore store;

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _courseCodeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _meetLinkController = TextEditingController();

  static const List<int> _palette = [
    0xFF6B4EFF,
    0xFF38BDF8,
    0xFF22C55E,
    0xFFF59E0B,
    0xFFEC4899,
  ];
  int _selectedColor = _palette.first;

  @override
  void dispose() {
    _nameController.dispose();
    _courseCodeController.dispose();
    _descriptionController.dispose();
    _meetLinkController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final rawLink = _meetLinkController.text.trim();
    final parsed = MeetLauncher.parseMeetUri(rawLink);
    final group = widget.store.createGroup(
      name: _nameController.text,
      courseCode: _courseCodeController.text,
      description: _descriptionController.text,
      accentColorValue: _selectedColor,
      defaultMeetLink: parsed?.toString() ?? (rawLink.isEmpty ? null : rawLink),
    );
    Navigator.of(context).pop(group);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Create Study Group',
                    style: TextStyle(
                      color: NexoraColors.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Group Name',
                  hintText: 'e.g. Computer Networks Cohort',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a group name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _courseCodeController,
                decoration: const InputDecoration(
                  labelText: 'Course / Module Code',
                  hintText: 'e.g. CSC 405',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Topics, lab goals, or project focus',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _meetLinkController,
                decoration: const InputDecoration(
                  labelText: 'Default Google Meet Link (optional)',
                  hintText: 'https://meet.google.com/abc-defg-hij',
                  prefixIcon: Icon(Icons.link),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  if (MeetLauncher.parseMeetUri(value) == null) {
                    return 'Enter a valid Google Meet URL or code (abc-defg-hij)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              const Text(
                'Group Accent Color',
                style: TextStyle(
                  color: NexoraColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: _palette.map((colorValue) {
                  final selected = colorValue == _selectedColor;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: InkWell(
                      onTap: () => setState(() => _selectedColor = colorValue),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(colorValue),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: Colors.white, width: 2.5)
                              : null,
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.group_add_outlined),
                  label: const Text('Create Group'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a modal sheet to add a member to [group].
Future<bool?> showAddMemberSheet(
  BuildContext context, {
  required NexoraStore store,
  required StudyGroup group,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NexoraColors.navySurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _AddMemberSheet(store: store, group: group),
  );
}

class _AddMemberSheet extends StatefulWidget {
  const _AddMemberSheet({
    required this.store,
    required this.group,
  });

  final NexoraStore store;
  final StudyGroup group;

  @override
  State<_AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends State<_AddMemberSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  UserRole _role = UserRole.student;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    widget.store.addMemberToGroup(
      groupId: widget.group.id,
      name: _nameController.text,
      email: _emailController.text,
      role: _role,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Add Member to ${widget.group.name}',
                      style: const TextStyle(
                        color: NexoraColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  hintText: 'e.g. Oluwaseun Adewale',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter member name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'student@nexora.edu',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              const Text(
                'Member Role',
                style: TextStyle(
                  color: NexoraColors.textSecondary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: UserRole.values.map((role) {
                  return ChoiceChip(
                    label: Text(role.label),
                    selected: _role == role,
                    onSelected: (_) => setState(() => _role = role),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Add Member'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
