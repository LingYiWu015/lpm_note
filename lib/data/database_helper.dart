import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/note.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('lpm_notes.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(path, version: 3, onCreate: _createDB, onUpgrade: _onUpgrade);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE notes ADD COLUMN pinyin_text TEXT DEFAULT \'\'');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE notes ADD COLUMN pinyin_short TEXT DEFAULT \'\'');
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        raw_text TEXT NOT NULL,
        pinyin_text TEXT DEFAULT '',
        pinyin_short TEXT DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        tags TEXT DEFAULT '',
        time_hint TEXT,
        resolved_time TEXT,
        type TEXT DEFAULT 'thought',
        source TEXT DEFAULT 'text',
        is_recurring INTEGER DEFAULT 0,
        recurrence_rule TEXT,
        notified INTEGER DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_notes_created_at ON notes(created_at DESC)',
    );
  }
}
