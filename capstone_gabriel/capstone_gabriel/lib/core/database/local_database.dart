import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalDatabase {
  LocalDatabase._();
  static Database? _db;

  static Future<Database> get instance async {
    if (kIsWeb) {
      throw UnsupportedError('SQLite is not available on web. Run on Android.');
    }
    return _db ??= await _open();
  }

  static Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'campusday.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE events (
            eventId TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            type TEXT NOT NULL,
            location TEXT NOT NULL,
            timeInfo TEXT NOT NULL,
            userId TEXT NOT NULL,
            latitude REAL,
            longitude REAL,
            reminderAt TEXT,
            syncStatus TEXT NOT NULL DEFAULT 'pending'
          )''');
        await db.execute(
            'CREATE INDEX idx_events_user ON events(userId, timeInfo)');
      },
    );
  }
}