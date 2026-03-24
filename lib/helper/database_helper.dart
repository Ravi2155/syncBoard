import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:syncboard/model/stroke.dart' show Stroke;

// The Vault: Handles saving and loading our translations
class DatabaseHelper {
  // 1. The Singleton setup
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // 2. Open the database (or create it if it doesn't exist)
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('syncboard.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 3, onCreate: _createDB,onUpgrade: _onUpgrade,);
  }

  // 3. Create the table structure (Matches our toMap method!)
  Future _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE strokes (
      id TEXT PRIMARY KEY,
      timestamp INTEGER,
      userId TEXT,
      color INTEGER,
      width REAL,
      points TEXT
    )
    ''');
  }

  // --- SDE-2 LOGIC: THE CRUD OPERATIONS --- //
Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // This command adds the column to the existing table without deleting data
      await db.execute('ALTER TABLE strokes ADD COLUMN userId TEXT DEFAULT "anonymous"');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE strokes ADD COLUMN timestamp INTEGER DEFAULT 0');
    }
  }

  Future<void> insertStroke(Stroke stroke) async {
    final db =  await instance.database;
    // We use ConflictAlgorithm.replace so if a stroke ID already exists, it updates it.
    await db.insert('strokes', stroke.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Stroke>> getAllStrokes() async {
    final db = await instance.database;
    // Fetch all rows from the table
    final maps = await db.query('strokes');
    // Translate the rows back into Stroke objects
    return maps.map((map) => Stroke.fromMap(map)).toList();
  }

  Future<void> clearAllStrokes() async {
    final db = await instance.database;
    await db.delete('strokes'); // Wipes the table
  }

  Future<int> deleteStroke(String id) async {
    final db = await instance.database;
    return await db.delete(
      'strokes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}