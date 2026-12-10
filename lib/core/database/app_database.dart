import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Offline-First Local Database (`sqflite`) cho CapGo.
/// Bao gồm bảng `local_sync_queue` (tuân thủ LWW) và các bảng cache cục bộ.
class AppDatabase {
  static const String _dbName = 'capgo_offline.db';
  static const int _dbVersion = 2;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);
    _database = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS local_sync_queue (
        id TEXT PRIMARY KEY,
        table_name TEXT NOT NULL,
        record_id TEXT NOT NULL,
        operation TEXT NOT NULL CHECK (operation IN ('UPSERT', 'DELETE')),
        payload_json TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        retry_count INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS profiles_local (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        username TEXT NOT NULL,
        email TEXT NOT NULL,
        password_hash TEXT,
        student_id TEXT NOT NULL,
        class_name TEXT NOT NULL,
        university TEXT NOT NULL,
        bio TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS posts_local (
        id TEXT PRIMARY KEY,
        author_id TEXT NOT NULL,
        author_name TEXT NOT NULL,
        content TEXT NOT NULL,
        topic TEXT NOT NULL,
        visibility TEXT NOT NULL,
        hashtags_json TEXT NOT NULL DEFAULT '[]',
        image_urls_json TEXT NOT NULL DEFAULT '[]',
        likes_count INTEGER NOT NULL DEFAULT 0,
        comments_count INTEGER NOT NULL DEFAULT 0,
        is_liked INTEGER NOT NULL DEFAULT 0,
        is_saved INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await _createFeedSupportingTables(db);

    await db.execute('''
      CREATE TABLE IF NOT EXISTS schedule_events_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT,
        location TEXT,
        color_hex TEXT NOT NULL,
        start_time TEXT NOT NULL,
        repeat_rule TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS courses_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        credits INTEGER NOT NULL,
        final_score_10 REAL,
        gpa_4 REAL,
        letter_grade TEXT,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS deadlines_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        course_name TEXT NOT NULL,
        title TEXT NOT NULL,
        due_at TEXT NOT NULL,
        status TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        category TEXT NOT NULL,
        note TEXT,
        merchant_name TEXT,
        transaction_date TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS documents_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        doc_type TEXT NOT NULL,
        content_text TEXT,
        ocr_latency_ms INTEGER,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS game_scores_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        player_name TEXT NOT NULL,
        game_type TEXT NOT NULL,
        mode_or_size TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        moves_count INTEGER NOT NULL,
        score INTEGER NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      for (final sql in const [
        "ALTER TABLE posts_local ADD COLUMN hashtags_json TEXT NOT NULL DEFAULT '[]'",
        "ALTER TABLE posts_local ADD COLUMN image_urls_json TEXT NOT NULL DEFAULT '[]'",
        'ALTER TABLE posts_local ADD COLUMN is_liked INTEGER NOT NULL DEFAULT 0',
        'ALTER TABLE posts_local ADD COLUMN is_saved INTEGER NOT NULL DEFAULT 0',
      ]) {
        try {
          await db.execute(sql);
        } catch (_) {
          // Cột đã tồn tại
        }
      }
      await _createFeedSupportingTables(db);
    }
  }

  Future<void> _createFeedSupportingTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS post_comments_local (
        id TEXT PRIMARY KEY,
        post_id TEXT NOT NULL,
        author_id TEXT NOT NULL,
        author_name TEXT NOT NULL,
        parent_id TEXT,
        content TEXT NOT NULL,
        likes_count INTEGER NOT NULL DEFAULT 0,
        is_liked INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS notifications_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        target_route TEXT,
        target_id TEXT,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS search_history_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        query TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> clearAllUserData() async {
    final db = await database;
    for (final table in const [
      'local_sync_queue',
      'profiles_local',
      'posts_local',
      'post_comments_local',
      'notifications_local',
      'search_history_local',
      'schedule_events_local',
      'courses_local',
      'deadlines_local',
      'transactions_local',
      'documents_local',
      'game_scores_local',
    ]) {
      await db.delete(table);
    }
  }
}
