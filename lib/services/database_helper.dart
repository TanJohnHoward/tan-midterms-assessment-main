import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';

/// Singleton SQLite database helper.
/// Manages the local 'tasks' and 'users' tables.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  static const String _dbName = 'strm_local.db';
  static const int _dbVersion = 2; // Incremented version for users table
  static const String _tableTasks = 'tasks';
  static const String _tableUsers = 'users';

  /// Returns the singleton [Database], opening it if needed.
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _createTables,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $_tableTasks (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        title       TEXT    NOT NULL,
        description TEXT    NOT NULL,
        priority    TEXT    NOT NULL DEFAULT 'medium',
        synced      INTEGER NOT NULL DEFAULT 0,
        userId      TEXT    NOT NULL,
        createdAt   TEXT    NOT NULL,
        firestoreId TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE $_tableUsers (
        uid         TEXT PRIMARY KEY,
        email       TEXT NOT NULL,
        displayName TEXT NOT NULL,
        createdAt   TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE $_tableUsers (
          uid         TEXT PRIMARY KEY,
          email       TEXT NOT NULL,
          displayName TEXT NOT NULL,
          createdAt   TEXT NOT NULL
        )
      ''');
    }
  }

  // ─── TASKS ──────────────────────────────────────────────────────────────

  /// Inserts a new task and returns its generated [id].
  Future<int> insertTask(TaskModel task) async {
    try {
      final db = await database;
      return await db.insert(
        _tableTasks,
        task.toSqliteMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      throw Exception('Failed to save task locally: $e');
    }
  }

  /// Returns all tasks for [userId], newest first.
  Future<List<TaskModel>> getTasksByUser(String userId) async {
    try {
      final db = await database;
      final maps = await db.query(
        _tableTasks,
        where: 'userId = ?',
        whereArgs: [userId],
        orderBy: 'createdAt DESC',
      );
      return maps.map(TaskModel.fromSqliteMap).toList();
    } catch (e) {
      throw Exception('Failed to load local tasks: $e');
    }
  }

  /// Returns only unsynced tasks (synced = 0) for [userId].
  Future<List<TaskModel>> getUnsyncedTasks(String userId) async {
    try {
      final db = await database;
      final maps = await db.query(
        _tableTasks,
        where: 'userId = ? AND synced = 0',
        whereArgs: [userId],
      );
      return maps.map(TaskModel.fromSqliteMap).toList();
    } catch (e) {
      throw Exception('Failed to load unsynced tasks: $e');
    }
  }

  /// Marks a task as synced and stores the Firestore document ID.
  Future<void> markAsSynced(int localId, String firestoreId) async {
    try {
      final db = await database;
      await db.update(
        _tableTasks,
        {'synced': 1, 'firestoreId': firestoreId},
        where: 'id = ?',
        whereArgs: [localId],
      );
    } catch (e) {
      throw Exception('Failed to mark task as synced: $e');
    }
  }

  /// Deletes a task by its local [id].
  Future<void> deleteTask(int id) async {
    try {
      final db = await database;
      await db.delete(_tableTasks, where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      throw Exception('Failed to delete task: $e');
    }
  }

  // ─── USERS ──────────────────────────────────────────────────────────────

  /// Inserts a user into the local database.
  Future<void> insertUser(UserModel user) async {
    try {
      final db = await database;
      await db.insert(
        _tableUsers,
        user.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      throw Exception('Failed to save user locally: $e');
    }
  }

  /// Retrieves a user by UID from the local database.
  Future<UserModel?> getUser(String uid) async {
    try {
      final db = await database;
      final maps = await db.query(
        _tableUsers,
        where: 'uid = ?',
        whereArgs: [uid],
      );
      if (maps.isNotEmpty) {
        return UserModel.fromMap(maps.first);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to load local user: $e');
    }
  }

  /// Closes the database connection.
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
