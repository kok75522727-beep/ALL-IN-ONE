import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DBHelper {
  static Database? _db;

  static Future<Database> get db async {
    if (_db != null) return _db!;
    final path = join(await getDatabasesPath(), 'utility_global.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE notes(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            content TEXT,
            updatedAt TEXT
          )
        ''');
      },
    );
    return _db!;
  }

  static Future<int> addNote(String title, String content) async {
    final database = await db;
    return database.insert('notes', {
      'title': title,
      'content': content,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  static Future<List>> fetchNotes() async {
    final database = await db;
    return database.query('notes', orderBy: 'id DESC');
  }

  static Future<int> updateNote(int id, String title, String content) async {
    final database = await db;
    return database.update(
      'notes',
      {
        'title': title,
        'content': content,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> deleteNote(int id) async {
    final database = await db;
    return database.delete('notes', where: 'id = ?', whereArgs: [id]);
  }
}
