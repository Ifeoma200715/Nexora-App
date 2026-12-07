import 'package:material_ui/material_ui.dart';

import '../models/nexora_models.dart';
import '../services/classroom_media_service.dart';
import '../services/nexora_store.dart';
import 'classroom_screen.dart';
import 'groups_screen.dart';
import 'home_screen.dart';
import 'meetings_screen.dart';
import 'profile_screen.dart';

typedef ClassroomMediaServiceFactory = ClassroomMediaService Function();

/// Primary 4-tab shell hosting Home, Groups, Meetings, and Profile.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.store,
    required this.mediaServiceFactory,
  });

  final NexoraStore store;
  final ClassroomMediaServiceFactory mediaServiceFactory;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  late final ClassroomMediaService _profileMediaService;

  @override
  void initState() {
    super.initState();
    _profileMediaService = widget.mediaServiceFactory();
    widget.store.initialize();
  }

  @override
  void dispose() {
    _profileMediaService.dispose();
    super.dispose();
  }

  void _openClassroom(ClassMeeting meeting) {
    final group = widget.store.groupById(meeting.groupId);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ClassroomScreen(
          meeting: meeting,
          localUser: widget.store.profile,
          mediaService: widget.mediaServiceFactory(),
          groupMembers: group?.members ?? const [],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final screens = [
          HomeScreen(
            store: widget.store,
            onOpenProfile: () => setState(() => _selectedIndex = 3),
            onOpenClassroom: _openClassroom,
          ),
          GroupsScreen(
            store: widget.store,
            onOpenClassroom: _openClassroom,
          ),
          MeetingsScreen(
            store: widget.store,
            onOpenClassroom: _openClassroom,
          ),
          ProfileScreen(
            store: widget.store,
            mediaService: _profileMediaService,
          ),
        ];

        return Scaffold(
          body: SafeArea(
            child: IndexedStack(
              index: _selectedIndex,
              children: screens,
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups),
                label: 'Groups',
              ),
              NavigationDestination(
                icon: Icon(Icons.event_note_outlined),
                selectedIcon: Icon(Icons.event_note),
                label: 'Meetings',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}
