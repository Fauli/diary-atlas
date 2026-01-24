import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backup/backup_service.dart';
import 'data/db.dart';
import 'data/repositories/entry_repository.dart';
import 'domain/entry.dart';
import 'notifications/notification_service.dart';
import 'ui/diary/entry_editor_screen.dart';
import 'ui/diary/timeline_screen.dart';
import 'ui/theme/app_theme.dart';
import 'widget/widget_service.dart';

/// Global navigator key for deep linking from widget
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Provider for the entry repository (used for widget deep linking)
final entryRepositoryProvider = Provider<EntryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return EntryRepository(db);
});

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

  // Initialize notifications
  await NotificationService().initialize();

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(database),
        backupServiceProvider.overrideWithValue(backupService),
        widgetServiceProvider.overrideWithValue(widgetService),
        entryRepositoryProvider.overrideWithValue(entryRepository),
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

class MemoryAtlasApp extends ConsumerStatefulWidget {
  const MemoryAtlasApp({super.key});

  @override
  ConsumerState<MemoryAtlasApp> createState() => _MemoryAtlasAppState();
}

class _MemoryAtlasAppState extends ConsumerState<MemoryAtlasApp> {
  static const _deepLinkChannel = EventChannel('com.memoryatlas.diary_atlas/deeplink');

  @override
  void initState() {
    super.initState();
    // Listen for deep links from widget clicks
    _deepLinkChannel.receiveBroadcastStream().listen((dynamic uri) {
      if (uri is String) {
        _handleDeepLink(uri);
      }
    });
  }

  void _handleDeepLink(String uriString) {
    // Parse entry ID from URI: memoryatlas://entry/{entryId}
    final uri = Uri.tryParse(uriString);
    if (uri != null && uri.host == 'entry' && uri.pathSegments.isNotEmpty) {
      final entryId = uri.pathSegments.first;
      _openEntry(entryId);
    }
  }

  Future<void> _openEntry(String entryId) async {
    final repository = ref.read(entryRepositoryProvider);
    final entry = await repository.getById(entryId);

    if (entry != null && navigatorKey.currentState != null) {
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (context) => EntryEditorScreen(entry: entry),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Memory Atlas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const TimelineScreen(),
    );
  }
}
