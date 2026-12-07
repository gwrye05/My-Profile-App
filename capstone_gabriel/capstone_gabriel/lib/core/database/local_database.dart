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
      version: 2,
      onCreate: (db, _) async {
        await _createEvents(db);
        await _createPlaces(db);
      },
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await _createPlaces(db);
      },
    );
  }

  static Future<void> _createEvents(Database db) async {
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
    await db.execute('CREATE INDEX idx_events_user ON events(userId, timeInfo)');
  }

  static Future<void> _createPlaces(Database db) async {
    await db.execute('''
      CREATE TABLE places (
        photoId TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        name TEXT NOT NULL,
        address TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        note TEXT NOT NULL DEFAULT '',
        imagePath TEXT NOT NULL,
        storage TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        syncStatus TEXT NOT NULL
      )''');
    await db.execute('CREATE INDEX idx_places_user ON places(userId, createdAt)');
  }
}