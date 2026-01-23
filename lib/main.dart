import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backup/backup_service.dart';
import 'data/db.dart';
import 'data/repositories/entry_repository.dart';
import 'ui/diary/timeline_screen.dart';
import 'ui/theme/app_theme.dart';
import 'widget/widget_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize database
  final database = AppDatabase();

  // Initialize backup service and check for auto-backup
  final backupService = BackupService(database);
  backupService.checkAndBackup(); // Fire-and-forget, runs in background

  // Initialize widget service
  final entryRepository = EntryRepository(database);
  final widgetService = WidgetService(entryRepository);

  // Register widget interactivity (for click handling)
  WidgetService.registerInteractivity();

  // Initial widget update
  widgetService.updateWidget();

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        backupServiceProvider.overrideWithValue(backupService),
        widgetServiceProvider.overrideWithValue(widgetService),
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

/// Provider for the widget service.
/// Overridden in main() with the pre-initialized instance.
final widgetServiceProvider = Provider<WidgetService>((ref) {
  throw UnimplementedError('WidgetService must be overridden in ProviderScope');
});

class MemoryAtlasApp extends StatelessWidget {
  const MemoryAtlasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Memory Atlas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const TimelineScreen(),
    );
  }
}
