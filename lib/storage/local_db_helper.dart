import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/device_model.dart';
import '../models/event_log_model.dart';

class LocalDbHelper {
  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = join(await getDatabasesPath(), 'smartroom.db');
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE devices (
            id TEXT PRIMARY KEY,
            uid TEXT,
            name TEXT,
            location TEXT,
            last_value REAL,
            unit TEXT,
            status TEXT,
            automation_enabled INTEGER,
            updated_at TEXT,
            is_synced INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE event_logs (
            id TEXT PRIMARY KEY,
            uid TEXT,
            device_id TEXT,
            device_name TEXT,
            message TEXT,
            recorded_value REAL,
            set_point REAL,
            created_at TEXT,
            is_synced INTEGER
          )
        ''');
      },
    );
  }

  Future<void> upsertDevice(DeviceModel device) async {
    final db = await database;
    await db.insert(
      'devices',
      device.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DeviceModel>> getDevices(String uid) async {
    final db = await database;
    final rows = await db.query(
      'devices',
      where: 'uid = ?',
      whereArgs: [uid],
      orderBy: 'updated_at DESC',
    );
    return rows.map(DeviceModel.fromJson).toList();
  }

  Future<void> insertEventLog(EventLogModel log) async {
    final db = await database;
    await db.insert(
      'event_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<EventLogModel>> getEventLogs(String uid) async {
    final db = await database;
    final rows = await db.query(
      'event_logs',
      where: 'uid = ?',
      whereArgs: [uid],
      orderBy: 'created_at DESC',
    );
    return rows.map(EventLogModel.fromJson).toList();
  }

  Future<List<EventLogModel>> getUnsyncedLogs(String uid) async {
    final db = await database;
    final rows = await db.query(
      'event_logs',
      where: 'uid = ? AND is_synced = ?',
      whereArgs: [uid, 0],
    );
    return rows.map(EventLogModel.fromJson).toList();
  }
}
