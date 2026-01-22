import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables/entries_table.dart';
import 'tables/photos_table.dart';
import 'tables/clusters_table.dart';

part 'db.g.dart';

/// The main database for Memory Atlas Diary.
///
/// Uses SQLite via drift with:
/// - WAL mode enabled for better concurrency
/// - FTS5 for full-text search on title/body/tags
@DriftDatabase(tables: [Entries, Photos, Clusters])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// For testing with an in-memory database.
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          // Create FTS5 virtual table for full-text search
          await customStatement('''
            CREATE VIRTUAL TABLE IF NOT EXISTS entries_fts USING fts5(
              id UNINDEXED,
              title,
              body,
              tags,
              content='entries',
              content_rowid='rowid'
            )
          ''');
          // Create triggers to keep FTS in sync
          await customStatement('''
            CREATE TRIGGER IF NOT EXISTS entries_ai AFTER INSERT ON entries BEGIN
              INSERT INTO entries_fts(rowid, id, title, body, tags)
              VALUES (NEW.rowid, NEW.id, NEW.title, NEW.body, NEW.tags);
            END
          ''');
          await customStatement('''
            CREATE TRIGGER IF NOT EXISTS entries_ad AFTER DELETE ON entries BEGIN
              INSERT INTO entries_fts(entries_fts, rowid, id, title, body, tags)
              VALUES ('delete', OLD.rowid, OLD.id, OLD.title, OLD.body, OLD.tags);
            END
          ''');
          await customStatement('''
            CREATE TRIGGER IF NOT EXISTS entries_au AFTER UPDATE ON entries BEGIN
              INSERT INTO entries_fts(entries_fts, rowid, id, title, body, tags)
              VALUES ('delete', OLD.rowid, OLD.id, OLD.title, OLD.body, OLD.tags);
              INSERT INTO entries_fts(rowid, id, title, body, tags)
              VALUES (NEW.rowid, NEW.id, NEW.title, NEW.body, NEW.tags);
            END
          ''');
        },
        onUpgrade: (Migrator m, int from, int to) async {
          // Migration from v1 to v2: Add AI columns
          if (from < 2) {
            await customStatement(
              'ALTER TABLE entries ADD COLUMN embedding TEXT',
            );
            await customStatement(
              'ALTER TABLE entries ADD COLUMN manual_cluster_override INTEGER NOT NULL DEFAULT 0',
            );
            await customStatement(
              'ALTER TABLE entries ADD COLUMN grouping_explanation TEXT',
            );
          }
        },
      );

  /// Full-text search on entries.
  Future<List<String>> searchEntries(String query) async {
    final results = await customSelect(
      'SELECT id FROM entries_fts WHERE entries_fts MATCH ?',
      variables: [Variable.withString(query)],
    ).get();
    return results.map((row) => row.read<String>('id')).toList();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'memory_atlas.db'));

    return NativeDatabase.createInBackground(
      file,
      setup: (db) {
        // Enable WAL mode for better concurrency and crash safety
        db.execute('PRAGMA journal_mode=WAL');
        // Enable foreign keys
        db.execute('PRAGMA foreign_keys=ON');
      },
    );
  });
}

/// Get the path to the database file.
Future<String> getDatabasePath() async {
  final dbFolder = await getApplicationDocumentsDirectory();
  return p.join(dbFolder.path, 'memory_atlas.db');
}
