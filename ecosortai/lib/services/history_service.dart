import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class HistoryService {
  static final HistoryService instance = HistoryService._();

  HistoryService._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await openDatabase(
      'ecosort_history.db',
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE scans (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            image_path TEXT NOT NULL,
            category TEXT NOT NULL,
            confidence REAL NOT NULL,
            scanned_at TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  Future<void> saveScan({
    required File imageFile,
    required String category,
    required double confidence,
  }) async {
    final directory = await getApplicationDocumentsDirectory();
    final imageDirectory = Directory('${directory.path}/scan_images');
    await imageDirectory.create(recursive: true);

    final filename = '${DateTime.now().microsecondsSinceEpoch}.jpg';
    final savedImage = await imageFile.copy('${imageDirectory.path}/$filename');

    try {
      final db = await database;
      await db.insert('scans', {
        'image_path': savedImage.path,
        'category': category.trim().toLowerCase(),
        'confidence': confidence,
        'scanned_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      if (await savedImage.exists()) {
        await savedImage.delete();
      }
      rethrow;
    }
  }

  Future<List> getScans() async {
    final db = await database;
    return db.query('scans', orderBy: 'id DESC');
  }

  Future<int> getScanCount() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS count FROM scans');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<void> deleteScan(int id, String imagePath) async {
    final db = await database;
    await db.delete('scans', where: 'id = ?', whereArgs: [id]);

    final image = File(imagePath);
    if (await image.exists()) {
      await image.delete();
    }
  }

  Future<void> clearAll() async {
    final db = await database;
    final rows = await db.query('scans', columns: ['image_path']);
    await db.delete('scans');

    for (final row in rows) {
      final path = row['image_path'] as String?;
      if (path == null) continue;
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}