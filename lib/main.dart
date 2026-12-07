import 'package:material_ui/material_ui.dart';

import 'screens/main_shell.dart';
import 'services/classroom_media_service.dart';
import 'services/nexora_store.dart';
import 'services/storage_service.dart';
import 'theme/nexora_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(NexoraApp());
}

/// Root widget for the Nexora virtual classroom & collaboration app.
class NexoraApp extends StatelessWidget {
  NexoraApp({
    super.key,
    NexoraStore? store,
    ClassroomMediaServiceFactory? mediaServiceFactory,
  })  : _store = store ?? NexoraStore(storage: StorageService()),
        _mediaServiceFactory =
            mediaServiceFactory ?? (() => WebRtcClassroomMediaService());

  final NexoraStore _store;
  final ClassroomMediaServiceFactory _mediaServiceFactory;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nexora',
      debugShowCheckedModeBanner: false,
      theme: buildNexoraTheme(),
      home: MainShell(
        store: _store,
        mediaServiceFactory: _mediaServiceFactory,
      ),
    );
  }
}
