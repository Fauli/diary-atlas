import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backup/backup_service.dart';
import 'data/db.dart';
import 'ui/diary/timeline_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize database
  final database = AppDatabase();

  // Initialize backup service and check for auto-backup
  final backupService = BackupService(database);
  backupService.checkAndBackup(); // Fire-and-forget, runs in background

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        backupServiceProvider.overrideWithValue(backupService),
      ],
      child: const MemoryAtlasApp(),
    ),
  );
}

/// Provider for the database instance.
final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('Database must be overridden in ProviderScope');
});

/// Provider for the backup service.
/// Overridden in main() with the pre-initialized instance.
final backupServiceProvider = Provider<BackupService>((ref) {
  throw UnimplementedError('BackupService must be overridden in ProviderScope');
});

class MemoryAtlasApp extends StatelessWidget {
  const MemoryAtlasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Memory Atlas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B7FD7),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'System',
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B7FD7),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        fontFamily: 'System',
      ),
      home: const TimelineScreen(),
    );
  }
}
