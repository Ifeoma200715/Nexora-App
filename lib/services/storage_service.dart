import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Persists Nexora app state as JSON in the platform documents directory.
///
/// Falls back to an in-memory no-op if platform channels or filesystem storage
/// are unavailable (such as inside widget tests).
class StorageService {
  StorageService({this.fileName = 'nexora_state.json'});

  final String fileName;

  Future<Map<String, dynamic>?> load() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      if (!await file.exists()) {
        return null;
      }
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Safe fallback when running in widget tests or without storage access.
    }
    return null;
  }

  Future<void> save(Map<String, dynamic> payload) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsString(jsonEncode(payload));
    } catch (_) {
      // Safe fallback when running in widget tests or without storage access.
    }
  }
}
