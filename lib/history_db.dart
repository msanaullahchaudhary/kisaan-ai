// =====================================================================
// history_db.dart
// PURPOSE: Save everything on the phone (works with no internet).
//
// We use SQLite (a small database that lives inside the phone).
// Three tables:
//
//   plants  -> the farmer's saved plants ("My Plants")
//     id, name, planted (date planted), place, created
//
//   scans   -> every leaf photo that was checked
//     id, time, label, confidence, image (heatmap file), photo (plain
//     photo file), area (estimated affected area), plant_id (which
//     plant, or empty), feedback ("correct" or the right disease name
//     when the farmer says the result was wrong)
//
//   sprays  -> the spray diary
//     id, product, date, waiting_days (from the pesticide label),
//     plant_id (optional), notes
//
// A scan with a plant_id belongs to that plant. Reading all scans of one
// plant, oldest first, gives us the progress report. Scans with feedback
// are new training data for a future model.
//
// Database versions: 1 = scans only, 2 = + plants, 3 = + photo,
// feedback and sprays. onUpgrade changes an old database without
// losing anything.
// =====================================================================
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

// One saved scan
class Scan {
  final int id;
  final DateTime time;
  final String label;
  final double confidence;
  final String imagePath; // heatmap picture
  final double area;      // estimated affected area, 0.0 to 1.0
  final int? plantId;     // null when the scan is not linked to a plant
  final String? feedback; // null, "correct", or the right label

  Scan(this.id, this.time, this.label, this.confidence, this.imagePath, this.area, this.plantId, this.feedback);
}

// One saved plant
class Plant {
  final int id;
  final String name;
  final DateTime planted; // date the plant was planted (to show its age)
  final String place;     // for example "Row 3, near the well"

  Plant(this.id, this.name, this.planted, this.place);

  // Age in days, counted from the planting date
  int get ageDays => DateTime.now().difference(planted).inDays;
}

// One entry in the spray diary
class Spray {
  final int id;
  final String product;   // name of the pesticide / fungicide
  final DateTime date;    // day it was sprayed
  final int waitingDays;  // days to wait before harvest (on the label)
  final int? plantId;
  final String notes;

  Spray(this.id, this.product, this.date, this.waitingDays, this.plantId, this.notes);

  // First day the fruit is safe to pick
  DateTime get safeDate => DateTime(date.year, date.month, date.day).add(Duration(days: waitingDays));

  // Days still to wait (0 = safe now)
  int get daysLeft {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final left = safeDate.difference(today).inDays;
    return left < 0 ? 0 : left;
  }
}

class HistoryDb {
  static Database? _db; // opened once, then reused

  static const _plantsTable = 'CREATE TABLE plants('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, planted INTEGER, place TEXT, created INTEGER)';
  static const _spraysTable = 'CREATE TABLE sprays('
      'id INTEGER PRIMARY KEY AUTOINCREMENT, product TEXT, date INTEGER, waiting_days INTEGER, '
      'plant_id INTEGER, notes TEXT)';

  // Open the database (create or upgrade the tables when needed)
  static Future<Database> _open() async {
    if (_db != null) return _db!;
    final folder = await getDatabasesPath();
    _db = await openDatabase(
      p.join(folder, 'kisaan.db'),
      version: 3,
      // A brand new phone: make all tables
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE scans('
            'id INTEGER PRIMARY KEY AUTOINCREMENT, time INTEGER, label TEXT, confidence REAL, '
            'image TEXT, photo TEXT, area REAL, plant_id INTEGER, feedback TEXT)');
        await db.execute(_plantsTable);
        await db.execute(_spraysTable);
      },
      // A phone with an older version: add only what is missing
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE scans ADD COLUMN area REAL');
          await db.execute('ALTER TABLE scans ADD COLUMN plant_id INTEGER');
          await db.execute(_plantsTable);
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE scans ADD COLUMN photo TEXT');
          await db.execute('ALTER TABLE scans ADD COLUMN feedback TEXT');
          await db.execute(_spraysTable);
        }
      },
    );
    return _db!;
  }

  // ------------------------------- scans -------------------------------

  // Save a new scan: write the pictures to files, then add a row.
  // Returns the new scan's id (used for the "Was this right?" feedback).
  static Future<int> add(String label, double confidence, Uint8List heatmapPng, double area,
      {int? plantId, Uint8List? photoPng}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final folder = await getApplicationDocumentsDirectory();
    final file = File(p.join(folder.path, 'scan_$now.png'));
    await file.writeAsBytes(heatmapPng);
    String? photoPath;
    if (photoPng != null) {
      final photoFile = File(p.join(folder.path, 'photo_$now.png'));
      await photoFile.writeAsBytes(photoPng);
      photoPath = photoFile.path;
    }

    final db = await _open();
    return db.insert('scans', {
      'time': now,
      'label': label,
      'confidence': confidence,
      'image': file.path,
      'photo': photoPath,
      'area': area,
      'plant_id': plantId,
    });
  }

  // Save the farmer's answer to "Was this result right?"
  static Future<void> setFeedback(int scanId, String feedback) async {
    final db = await _open();
    await db.update('scans', {'feedback': feedback}, where: 'id = ?', whereArgs: [scanId]);
  }

  // Turn one database row into a Scan
  static Scan _toScan(Map<String, Object?> row) {
    return Scan(
      row['id'] as int,
      DateTime.fromMillisecondsSinceEpoch(row['time'] as int),
      row['label'] as String,
      (row['confidence'] as num).toDouble(),
      row['image'] as String,
      ((row['area'] ?? 0) as num).toDouble(), // old scans have no area
      row['plant_id'] as int?,
      row['feedback'] as String?,
    );
  }

  // Read all scans, newest first
  static Future<List<Scan>> all() async {
    final db = await _open();
    final rows = await db.query('scans', orderBy: 'time DESC');
    return rows.map(_toScan).toList();
  }

  // Read the scans of one plant, OLDEST first (for the progress chart)
  static Future<List<Scan>> forPlant(int plantId) async {
    final db = await _open();
    final rows = await db.query('scans', where: 'plant_id = ?', whereArgs: [plantId], orderBy: 'time ASC');
    return rows.map(_toScan).toList();
  }

  // Delete one scan and its pictures
  static Future<void> delete(Scan scan) async {
    final db = await _open();
    final rows = await db.query('scans', columns: ['photo'], where: 'id = ?', whereArgs: [scan.id]);
    await db.delete('scans', where: 'id = ?', whereArgs: [scan.id]);
    final paths = [scan.imagePath, if (rows.isNotEmpty && rows.first['photo'] != null) rows.first['photo'] as String];
    for (final path in paths) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }

  // ------------------------------- plants ------------------------------

  // Add a plant and return its new id
  static Future<int> addPlant(String name, DateTime planted, String place) async {
    final db = await _open();
    return db.insert('plants', {
      'name': name,
      'planted': planted.millisecondsSinceEpoch,
      'place': place,
      'created': DateTime.now().millisecondsSinceEpoch,
    });
  }

  // Read all plants, newest first
  static Future<List<Plant>> plants() async {
    final db = await _open();
    final rows = await db.query('plants', orderBy: 'created DESC');
    final list = <Plant>[];
    for (final row in rows) {
      list.add(Plant(
        row['id'] as int,
        row['name'] as String,
        DateTime.fromMillisecondsSinceEpoch(row['planted'] as int),
        (row['place'] ?? '') as String,
      ));
    }
    return list;
  }

  // Delete a plant. Its scans stay in "Past scans" but are unlinked.
  static Future<void> deletePlant(int plantId) async {
    final db = await _open();
    await db.update('scans', {'plant_id': null}, where: 'plant_id = ?', whereArgs: [plantId]);
    await db.update('sprays', {'plant_id': null}, where: 'plant_id = ?', whereArgs: [plantId]);
    await db.delete('plants', where: 'id = ?', whereArgs: [plantId]);
  }

  // ------------------------------- sprays ------------------------------

  static Future<int> addSpray(String product, DateTime date, int waitingDays, int? plantId, String notes) async {
    final db = await _open();
    return db.insert('sprays', {
      'product': product,
      'date': date.millisecondsSinceEpoch,
      'waiting_days': waitingDays,
      'plant_id': plantId,
      'notes': notes,
    });
  }

  // Read all sprays, newest first
  static Future<List<Spray>> sprays() async {
    final db = await _open();
    final rows = await db.query('sprays', orderBy: 'date DESC');
    final list = <Spray>[];
    for (final row in rows) {
      list.add(Spray(
        row['id'] as int,
        row['product'] as String,
        DateTime.fromMillisecondsSinceEpoch(row['date'] as int),
        row['waiting_days'] as int,
        row['plant_id'] as int?,
        (row['notes'] ?? '') as String,
      ));
    }
    return list;
  }

  static Future<void> deleteSpray(int sprayId) async {
    final db = await _open();
    await db.delete('sprays', where: 'id = ?', whereArgs: [sprayId]);
  }
}
