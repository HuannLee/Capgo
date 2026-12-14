import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../features/study/data/deadline_schema.dart';

/// Offline-First Local Database (`sqflite`) cho CapGo.
/// Bao gồm bảng `local_sync_queue` (tuân thủ LWW) và các bảng cache cục bộ.
class AppDatabase {
  static const String _dbName = 'capgo_offline.db';
  static const int _dbVersion = 21;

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
        major TEXT NOT NULL DEFAULT 'Công nghệ thông tin',
        cohort TEXT NOT NULL DEFAULT '2024 – 2028',
        avatar_url TEXT,
        theme_mode TEXT NOT NULL DEFAULT 'light',
        font_scale TEXT NOT NULL DEFAULT 'medium',
        reduce_motion INTEGER NOT NULL DEFAULT 0,
        language TEXT NOT NULL DEFAULT 'vi',
        privacy_settings_json TEXT NOT NULL DEFAULT '{"profile_visibility":"everyone","show_school_major":true,"show_email":false,"show_online":true,"filter_stranger_messages":true}',
        notification_settings_json TEXT NOT NULL DEFAULT '{"push_enabled":true,"messages":true,"friend_requests":true,"comments":true,"study_reminders":true,"sound":true,"class_remind_minutes":15,"deadline_remind_days":1,"daily_repeat":true}',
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
    await _createChatTables(db);
    await _createCallTables(db);
    await _createCommunityTables(db);
    await _createSemesterTable(db);
    await _createProfileTables(db);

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
        semester_id TEXT,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        credits INTEGER NOT NULL,
        final_score_10 REAL,
        gpa_4 REAL,
        letter_grade TEXT,
        grade_components TEXT,
        class_code TEXT,
        class_weekday INTEGER,
        class_start_minute INTEGER,
        class_end_minute INTEGER,
        class_room TEXT,
        updated_at TEXT NOT NULL
      )
    ''');
    await _createSemesterCourseIndex(db);
    await _createGpaTargets(db);
    await _createExamTable(db);
    await _createSelfStudyTables(db);
    await _createPracticeTables(db);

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
        receipt_image_url TEXT,
        ocr_raw_text TEXT,
        ocr_latency_ms INTEGER,
        transaction_date TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await _createFinanceTables(db);

    await _ensureDocuments(db);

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
        won INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');
    await ensureDeadlineSchema(db);
    await _studyTools(db);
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
    if (oldVersion < 3) {
      await _createChatTables(db);
    }
    if (oldVersion < 4) {
      await _createCallTables(db);
    }
    if (oldVersion < 5) {
      await _createCommunityTables(db);
    }
    if (oldVersion < 12) {
      // Deadline v11 lacks timetable additions from develop v10.
      await _upgradeMergedSchema(db);
      await ensureDeadlineSchema(db);
    }
    if (oldVersion < 18) {
      // Develop v16 lacks document metadata. TV2-06 v17 lacks self-study tables.
      await _addMissingColumns(db, 'courses_local', const [
        'grade_components TEXT',
      ]);
      await _createGpaTargets(db);
      await _createSelfStudyTables(db);
      await _createPracticeTables(db);
      await _ensureDocuments(db);
    }
    if (oldVersion < 19) await ensureDeadlineSchema(db);
    if (oldVersion < 20) {
      await _addMissingColumns(db, 'gpa_targets_local', const [
        'grade_scale TEXT',
      ]);
    }
    if (oldVersion < 21) await _studyTools(db);
  }

  Future<void> _studyTools(Database db) async {
    await _addMissingColumns(db, 'study_sessions_local', const [
      'course_id TEXT',
      'course_name TEXT',
      'task_id TEXT',
      'task_title TEXT',
      'completed INTEGER',
    ]);
    await _addMissingColumns(db, 'study_goals_local', const [
      'due_at TEXT',
      'completed INTEGER NOT NULL DEFAULT 0',
    ]);
    await _addMissingColumns(db, 'flashcard_decks_local', const [
      'course_id TEXT',
    ]);
    await db.execute(
      'CREATE TABLE IF NOT EXISTS focus_targets_local(user_id TEXT PRIMARY KEY,minutes INTEGER NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS study_pins_local(user_id TEXT NOT NULL,task_id TEXT NOT NULL,PRIMARY KEY(user_id,task_id))',
    );
    for (final table in ['quiz_sets_local', 'quiz_results_local']) {
      await db.execute(
        'CREATE TABLE IF NOT EXISTS $table(user_id TEXT NOT NULL,id TEXT NOT NULL,updated_at INTEGER NOT NULL,payload TEXT NOT NULL,PRIMARY KEY(user_id,id))',
      );
    }
  }

  Future<void> _ensureDocuments(Database db) async {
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
    await _addMissingColumns(db, 'documents_local', const [
      'file_url TEXT',
      'resource_kind TEXT',
      'course_id TEXT',
      'course_name TEXT',
      'folder_name TEXT',
      'local_path TEXT',
      'size_bytes INTEGER',
      "access_level TEXT NOT NULL DEFAULT 'private'",
      'is_saved INTEGER NOT NULL DEFAULT 0',
      'current_page INTEGER',
      'page_count INTEGER',
      'read_at TEXT',
      'bookmarks TEXT',
      'annotations_json TEXT',
      'body_json TEXT',
      'published_access TEXT',
      'pending INTEGER NOT NULL DEFAULT 0',
      'remote_owner TEXT',
    ]);
    await db.execute('''
      CREATE TABLE IF NOT EXISTS document_versions_local (
        user_id TEXT NOT NULL, document_id TEXT NOT NULL,
        version_number INTEGER NOT NULL, content_snapshot TEXT NOT NULL,
        summary TEXT NOT NULL, created_at TEXT NOT NULL,
        PRIMARY KEY(user_id, document_id, version_number)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS document_revocations (
        user_id TEXT NOT NULL, document_id TEXT NOT NULL, object_key TEXT,
        PRIMARY KEY(user_id, document_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS documents_owner_updated '
      'ON documents_local(user_id, updated_at DESC)',
    );
  }

  Future<void> _createGpaTargets(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS gpa_targets_local (
      user_id TEXT PRIMARY KEY,
      target REAL NOT NULL, grade_scale TEXT
    )
  ''');

  Future<void> _upgradeMergedSchema(Database db) async {
    // The Study and develop branches assigned versions 6–8 independently.
    // Check the installed schema before applying either branch's additions.
    await _createSemesterTable(db);
    await _addMissingColumns(db, 'courses_local', const [
      'semester_id TEXT',
      'class_code TEXT',
      'class_weekday INTEGER',
      'class_start_minute INTEGER',
      'class_end_minute INTEGER',
      'class_room TEXT',
    ]);
    await _createSemesterCourseIndex(db);
    await _createExamTable(db);

    await _addMissingColumns(db, 'transactions_local', const [
      'receipt_image_url TEXT',
      'ocr_raw_text TEXT',
      'ocr_latency_ms INTEGER',
    ]);
    await _createFinanceTables(db);
    await _addMissingColumns(db, 'game_scores_local', const [
      'won INTEGER NOT NULL DEFAULT 1',
    ]);
    await _addMissingColumns(db, 'profiles_local', const [
      "major TEXT NOT NULL DEFAULT 'Công nghệ thông tin'",
      "cohort TEXT NOT NULL DEFAULT '2024 – 2028'",
      'avatar_url TEXT',
      "theme_mode TEXT NOT NULL DEFAULT 'light'",
      "font_scale TEXT NOT NULL DEFAULT 'medium'",
      'reduce_motion INTEGER NOT NULL DEFAULT 0',
      "language TEXT NOT NULL DEFAULT 'vi'",
      '''privacy_settings_json TEXT NOT NULL DEFAULT '{"profile_visibility":"everyone","show_school_major":true,"show_email":false,"filter_stranger_messages":true}' ''',
      '''notification_settings_json TEXT NOT NULL DEFAULT '{"push_enabled":true,"messages":true,"friend_requests":true,"comments":true,"study_reminders":true,"sound":true,"class_remind_minutes":15,"deadline_remind_days":1,"daily_repeat":true}' ''',
    ]);
    await _createProfileTables(db);
  }

  Future<void> _addMissingColumns(
    Database db,
    String table,
    List<String> definitions,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    final existing = columns.map((column) => column['name']).toSet();
    for (final definition in definitions) {
      final name = definition.split(' ').first;
      if (!existing.contains(name)) {
        await db.execute('ALTER TABLE $table ADD COLUMN $definition');
      }
    }
  }

  Future<void> _createPracticeTables(Database db) async {
    final batch = db.batch();
    batch.execute('''
      CREATE TABLE IF NOT EXISTS flashcard_decks_local (
        user_id TEXT NOT NULL,
        id TEXT NOT NULL,
        title TEXT NOT NULL,
        PRIMARY KEY (user_id, id)
      )
    ''');
    batch.execute('''
      CREATE TABLE IF NOT EXISTS flashcards_local (
        user_id TEXT NOT NULL,
        deck_id TEXT NOT NULL,
        id TEXT NOT NULL,
        front_text TEXT NOT NULL,
        back_text TEXT NOT NULL,
        tags TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        next_review_at INTEGER NOT NULL,
        last_rating TEXT,
        PRIMARY KEY (user_id, deck_id, id)
      )
    ''');
    batch.execute('''
      CREATE TABLE IF NOT EXISTS flashcard_review_days_local (
        user_id TEXT NOT NULL,
        deck_id TEXT NOT NULL,
        study_day TEXT NOT NULL,
        PRIMARY KEY (user_id, deck_id, study_day)
      )
    ''');
    batch.execute('''
      CREATE TABLE IF NOT EXISTS study_goals_local (
        user_id TEXT NOT NULL,
        id TEXT NOT NULL,
        title TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        PRIMARY KEY (user_id, id)
      )
    ''');
    await batch.commit(noResult: true);
  }

  Future<void> _createSelfStudyTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS study_sessions_local (
        user_id TEXT NOT NULL,
        id TEXT NOT NULL,
        intervals TEXT NOT NULL,
        PRIMARY KEY (user_id, id)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exam_review_plans_local (
        user_id TEXT NOT NULL,
        exam_id TEXT NOT NULL,
        course_name TEXT NOT NULL,
        starts_at TEXT NOT NULL,
        minutes_per_day INTEGER NOT NULL,
        weekdays TEXT NOT NULL,
        days TEXT NOT NULL,
        PRIMARY KEY (user_id, exam_id)
      )
    ''');
  }

  Future<void> _createExamTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exams_local (
        id TEXT PRIMARY KEY,
        course_id TEXT NOT NULL,
        starts_at TEXT NOT NULL,
        exam_type TEXT,
        room TEXT,
        seat_number TEXT,
        duration_minutes INTEGER,
        weight_percent INTEGER,
        exam_format TEXT,
        topics TEXT,
        checklist TEXT
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS exams_local_course ON exams_local (course_id)
    ''');
  }

  Future<void> _createSemesterCourseIndex(Database db) async {
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS courses_local_semester_code
      ON courses_local (user_id, semester_id, code COLLATE NOCASE)
    ''');
  }

  Future<void> _createSemesterTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS semesters_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        academic_year TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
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

  Future<void> _createChatTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS conversations_local (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        is_group INTEGER NOT NULL,
        peer_id TEXT,
        last_message_text TEXT,
        last_message_at TEXT,
        unread_count INTEGER NOT NULL DEFAULT 0,
        permissions_json TEXT NOT NULL DEFAULT '{}',
        require_approval INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS conversation_members_local (
        id TEXT PRIMARY KEY,
        conversation_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        full_name TEXT NOT NULL,
        class_name TEXT NOT NULL,
        role TEXT NOT NULL,
        status TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS messages_local (
        id TEXT PRIMARY KEY,
        conversation_id TEXT NOT NULL,
        sender_id TEXT NOT NULL,
        sender_name TEXT NOT NULL,
        content TEXT,
        message_type TEXT NOT NULL,
        media_urls_json TEXT NOT NULL DEFAULT '[]',
        file_name TEXT,
        file_size_bytes INTEGER,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        pin_category TEXT DEFAULT 'general',
        scheduled_at TEXT,
        is_sent INTEGER NOT NULL DEFAULT 1,
        likes_count INTEGER NOT NULL DEFAULT 0,
        is_liked INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS group_polls_local (
        id TEXT PRIMARY KEY,
        conversation_id TEXT NOT NULL,
        creator_name TEXT NOT NULL,
        question TEXT NOT NULL,
        options_json TEXT NOT NULL,
        allow_multiple INTEGER NOT NULL DEFAULT 0,
        is_anonymous INTEGER NOT NULL DEFAULT 0,
        closes_at TEXT,
        is_closed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS friendships_local (
        id TEXT PRIMARY KEY,
        peer_id TEXT NOT NULL,
        peer_name TEXT NOT NULL,
        peer_username TEXT NOT NULL,
        class_name TEXT NOT NULL,
        major TEXT NOT NULL,
        mutual_friends INTEGER NOT NULL DEFAULT 0,
        common_courses TEXT NOT NULL DEFAULT '',
        bio TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL,
        direction TEXT NOT NULL,
        is_online INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS friend_lists_local (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        member_ids_json TEXT NOT NULL DEFAULT '[]',
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createCallTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS call_sessions_local (
        id TEXT PRIMARY KEY,
        conversation_id TEXT NOT NULL,
        conversation_title TEXT NOT NULL,
        initiator_id TEXT NOT NULL,
        status TEXT NOT NULL,
        participant_ids_json TEXT NOT NULL DEFAULT '[]',
        started_at TEXT NOT NULL,
        ended_at TEXT,
        duration_seconds INTEGER NOT NULL DEFAULT 0,
        quality_rating INTEGER,
        rating_feedback TEXT,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createCommunityTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS communities_local (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        rules TEXT NOT NULL,
        members_count INTEGER NOT NULL DEFAULT 0,
        weekly_posts_count INTEGER NOT NULL DEFAULT 0,
        requires_approval INTEGER NOT NULL DEFAULT 1,
        membership_status TEXT NOT NULL DEFAULT 'none',
        membership_role TEXT NOT NULL DEFAULT 'learner',
        learning_goal TEXT,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS community_posts_local (
        id TEXT PRIMARY KEY,
        community_id TEXT NOT NULL,
        author_name TEXT NOT NULL,
        content TEXT NOT NULL,
        is_pinned INTEGER NOT NULL DEFAULT 0,
        likes_count INTEGER NOT NULL DEFAULT 0,
        comments_count INTEGER NOT NULL DEFAULT 0,
        is_hidden INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS content_reports_local (
        id TEXT PRIMARY KEY,
        reporter_id TEXT NOT NULL,
        post_id TEXT NOT NULL,
        reason TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        evidence_path TEXT,
        hide_from_reporter INTEGER NOT NULL DEFAULT 1,
        status TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS campus_events_local (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        speaker TEXT NOT NULL,
        event_date TEXT NOT NULL,
        end_time TEXT NOT NULL,
        location TEXT NOT NULL,
        is_free INTEGER NOT NULL DEFAULT 1,
        capacity INTEGER NOT NULL DEFAULT 100,
        remaining_slots INTEGER NOT NULL DEFAULT 50,
        perks_json TEXT NOT NULL DEFAULT '[]',
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS event_registrations_local (
        id TEXT PRIMARY KEY,
        event_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        full_name TEXT NOT NULL,
        student_code TEXT NOT NULL,
        email TEXT NOT NULL,
        ticket_type TEXT NOT NULL,
        qr_code TEXT NOT NULL UNIQUE,
        checked_in INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS campus_locations_local (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        zone TEXT NOT NULL,
        building_code TEXT NOT NULL,
        description TEXT NOT NULL,
        operating_hours TEXT NOT NULL,
        floor_info TEXT NOT NULL,
        map_x REAL NOT NULL DEFAULT 0.5,
        map_y REAL NOT NULL DEFAULT 0.5,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS study_rooms_local (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        building TEXT NOT NULL,
        capacity_range TEXT NOT NULL,
        facilities_json TEXT NOT NULL DEFAULT '[]',
        is_active INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS room_bookings_local (
        id TEXT PRIMARY KEY,
        room_id TEXT NOT NULL,
        room_name TEXT NOT NULL,
        building TEXT NOT NULL,
        user_id TEXT NOT NULL,
        booking_date TEXT NOT NULL,
        time_slot TEXT NOT NULL,
        purpose TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'confirmed',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS lost_found_items_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        author_name TEXT NOT NULL,
        item_type TEXT NOT NULL,
        title TEXT NOT NULL,
        location TEXT NOT NULL,
        occurred_at TEXT NOT NULL,
        description TEXT NOT NULL,
        image_url TEXT,
        is_resolved INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createFinanceTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        category TEXT NOT NULL,
        month_key TEXT NOT NULL,
        limit_amount INTEGER NOT NULL,
        alert_enabled INTEGER NOT NULL DEFAULT 1,
        alert_threshold_percent INTEGER NOT NULL DEFAULT 80,
        updated_at TEXT NOT NULL,
        UNIQUE(user_id, category, month_key)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS savings_goals_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        target_amount INTEGER NOT NULL,
        current_amount INTEGER NOT NULL DEFAULT 0,
        target_date TEXT NOT NULL,
        monthly_suggestion INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS recurring_transactions_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        category TEXT NOT NULL,
        frequency TEXT NOT NULL,
        day_of_period INTEGER NOT NULL DEFAULT 1,
        next_due_date TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS group_funds_local (
        id TEXT PRIMARY KEY,
        creator_id TEXT NOT NULL,
        group_name TEXT NOT NULL,
        balance INTEGER NOT NULL DEFAULT 0,
        member_names_json TEXT NOT NULL DEFAULT '[]',
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS group_fund_entries_local (
        id TEXT PRIMARY KEY,
        fund_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        member_name TEXT NOT NULL,
        entry_type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        description TEXT NOT NULL,
        confirmed_count INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bill_splits_local (
        id TEXT PRIMARY KEY,
        creator_id TEXT NOT NULL,
        title TEXT NOT NULL,
        total_amount INTEGER NOT NULL,
        split_mode TEXT NOT NULL,
        participants_json TEXT NOT NULL DEFAULT '[]',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS debt_records_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        counterparty_name TEXT NOT NULL,
        direction TEXT NOT NULL,
        amount INTEGER NOT NULL,
        description TEXT NOT NULL,
        due_date TEXT,
        is_settled INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createProfileTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS blocked_users_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        blocked_user_id TEXT NOT NULL,
        blocked_name TEXT NOT NULL,
        blocked_username TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE(user_id, blocked_user_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS saved_items_local (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        item_type TEXT NOT NULL,
        reference_id TEXT,
        title TEXT NOT NULL,
        subtitle TEXT,
        url TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> clearSocialSessionCache() async {
    final db = await database;
    for (final table in const [
      'local_sync_queue',
      'posts_local',
      'post_comments_local',
      'notifications_local',
      'search_history_local',
      'conversations_local',
      'conversation_members_local',
      'messages_local',
      'group_polls_local',
      'friendships_local',
      'friend_lists_local',
      'call_sessions_local',
    ]) {
      await db.delete(table);
    }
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
      'conversations_local',
      'conversation_members_local',
      'messages_local',
      'group_polls_local',
      'friendships_local',
      'friend_lists_local',
      'call_sessions_local',
      'communities_local',
      'community_posts_local',
      'content_reports_local',
      'campus_events_local',
      'event_registrations_local',
      'campus_locations_local',
      'study_rooms_local',
      'room_bookings_local',
      'lost_found_items_local',
      'schedule_events_local',
      'quiz_sets_local',
      'quiz_results_local',
      'focus_targets_local',
      'study_pins_local',
      'study_sessions_local',
      'exam_review_plans_local',
      'study_goals_local',
      'flashcard_review_days_local',
      'flashcards_local',
      'flashcard_decks_local',
      'exams_local',
      'semesters_local',
      'courses_local',
      'gpa_targets_local',
      'deadlines_local',
      'transactions_local',
      'budgets_local',
      'savings_goals_local',
      'recurring_transactions_local',
      'group_funds_local',
      'group_fund_entries_local',
      'bill_splits_local',
      'debt_records_local',
      'documents_local',
      'document_versions_local',
      'document_revocations',
      'game_scores_local',
      'blocked_users_local',
      'saved_items_local',
    ]) {
      await db.delete(table);
    }
  }
}
