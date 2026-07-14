import 'package:flutter/foundation.dart';
import 'package:lpinyin/lpinyin.dart';
import 'package:sqflite/sqflite.dart';
import '../models/note.dart';
import 'database_helper.dart';

class NoteRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  /// Generate pinyin string from Chinese text for fuzzy search.
  static String toPinyin(String text) {
    return PinyinHelper.getPinyin(
      text,
      separator: '',
      format: PinyinFormat.WITHOUT_TONE,
    );
  }

  /// Generate pinyin short (first letter of each character).
  /// e.g. "测试" → "cs"
  static String toPinyinShort(String text) {
    return PinyinHelper.getShortPinyin(text);
  }

  Future<int> insert(Note note) async {
    final db = await _dbHelper.database;
    final pinyinText = toPinyin(note.rawText);
    final pinyinShort = toPinyinShort(note.rawText);
    final enriched = note.copyWith(
      pinyinText: pinyinText,
      pinyinShort: pinyinShort,
    );
    return await db.insert('notes', enriched.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Note>> getAll() async {
    final db = await _dbHelper.database;
    final maps = await db.query('notes', orderBy: 'created_at DESC');
    return maps.map((map) => Note.fromJson(map)).toList();
  }

  Future<Note?> getById(String id) async {
    final db = await _dbHelper.database;
    final maps = await db.query('notes', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Note.fromJson(maps.first);
  }

  Future<int> delete(String id) async {
    final db = await _dbHelper.database;
    return await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> update(Note note) async {
    final db = await _dbHelper.database;
    final pinyinText = toPinyin(note.rawText);
    final pinyinShort = toPinyinShort(note.rawText);
    final enriched = note.copyWith(
      pinyinText: pinyinText,
      pinyinShort: pinyinShort,
    );
    return await db.update('notes', enriched.toJson(),
        where: 'id = ?', whereArgs: [note.id]);
  }

  Future<List<Note>> search(String query) async {
    final db = await _dbHelper.database;
    final pinyinQuery = toPinyin(query);
    debugPrint('Search: query="$query" pinyin="$pinyinQuery"');
    final maps = await db.query('notes',
        where: 'raw_text LIKE ? OR pinyin_text LIKE ? OR pinyin_short LIKE ?',
        whereArgs: ['%$query%', '%$pinyinQuery%', '%$query%'],
        orderBy: 'created_at DESC');
    debugPrint('Search: found ${maps.length} results');
    for (final m in maps) {
      debugPrint('  - "${m['raw_text']}" pinyin="${m['pinyin_text']}" short="${m['pinyin_short']}"');
    }
    return maps.map((map) => Note.fromJson(map)).toList();
  }

  /// Backfill pinyin for notes that have empty pinyin_text.
  Future<int> backfillPinyin() async {
    final db = await _dbHelper.database;
    final maps = await db.query('notes',
        where: "(pinyin_text IS NULL OR pinyin_text = '') OR (pinyin_short IS NULL OR pinyin_short = '')");
    int count = 0;
    for (final m in maps) {
      final text = m['raw_text'] as String;
      final pinyin = toPinyin(text);
      final short = toPinyinShort(text);
      if (pinyin.isNotEmpty) {
        await db.update('notes', {
          'pinyin_text': pinyin,
          'pinyin_short': short,
        }, where: 'id = ?', whereArgs: [m['id']]);
        count++;
      }
    }
    return count;
  }

  Future<List<Note>> getPendingNotifications() async {
    final db = await _dbHelper.database;
    final maps = await db.query('notes',
        where:
            'resolved_time IS NOT NULL AND notified = 0 AND resolved_time <= ?',
        whereArgs: [DateTime.now().toIso8601String()],
        orderBy: 'resolved_time ASC');
    return maps.map((map) => Note.fromJson(map)).toList();
  }

  Future<int> getCount() async {
    final db = await _dbHelper.database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM notes');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
