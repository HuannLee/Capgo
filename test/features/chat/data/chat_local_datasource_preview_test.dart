import 'package:capgo/core/database/app_database.dart';
import 'package:capgo/features/chat/data/datasources/chat_local_datasource.dart';
import 'package:capgo/features/chat/data/models/chat_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqflite/sqflite.dart';

class _MockAppDb extends Mock implements AppDatabase {}

class _MockDb extends Mock implements Database {}

void main() {
  late _MockAppDb mockAppDb;
  late _MockDb mockDb;
  late ChatLocalDataSourceImpl dataSource;
  late Map<String, Map<String, Object?>> convTable;
  late Map<String, Map<String, Object?>> msgTable;

  setUp(() {
    mockAppDb = _MockAppDb();
    mockDb = _MockDb();
    dataSource = ChatLocalDataSourceImpl(mockAppDb);
    convTable = {};
    msgTable = {};

    when(() => mockAppDb.database).thenAnswer((_) async => mockDb);

    when(
      () => mockDb.insert(
        any(),
        any(),
        conflictAlgorithm: any(named: 'conflictAlgorithm'),
      ),
    ).thenAnswer((inv) async {
      final table = inv.positionalArguments[0] as String;
      final values = Map<String, Object?>.from(
        inv.positionalArguments[1] as Map<String, Object?>,
      );
      final id = values['id'] as String;
      if (table == 'conversations_local') {
        convTable[id] = values;
      } else if (table == 'messages_local') {
        msgTable[id] = values;
      }
      return 1;
    });

    when(
      () => mockDb.update(
        any(),
        any(),
        where: any(named: 'where'),
        whereArgs: any(named: 'whereArgs'),
      ),
    ).thenAnswer((inv) async {
      final table = inv.positionalArguments[0] as String;
      final values = Map<String, Object?>.from(
        inv.positionalArguments[1] as Map<String, Object?>,
      );
      final whereArgs = inv.namedArguments[#whereArgs] as List<Object?>?;
      if (table == 'conversations_local' &&
          whereArgs != null &&
          whereArgs.isNotEmpty) {
        final id = whereArgs.first as String;
        final existing = convTable[id];
        if (existing != null) {
          existing.addAll(values);
          return 1;
        }
      }
      return 0;
    });

    when(
      () => mockDb.query(
        'conversations_local',
        where: any(named: 'where'),
        whereArgs: any(named: 'whereArgs'),
        orderBy: any(named: 'orderBy'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((inv) async {
      final where = inv.namedArguments[#where] as String?;
      final whereArgs = inv.namedArguments[#whereArgs] as List<Object?>?;
      final limit = inv.namedArguments[#limit] as int?;
      var rows = convTable.values.map((e) => Map<String, Object?>.from(e)).toList();
      if (where == 'id = ?' && whereArgs != null && whereArgs.isNotEmpty) {
        final targetId = whereArgs.first as String;
        rows = rows.where((r) => r['id'] == targetId).toList();
      }
      if (limit != null && rows.length > limit) {
        rows = rows.take(limit).toList();
      }
      return rows;
    });

    when(
      () => mockDb.query(
        'messages_local',
        where: any(named: 'where'),
        whereArgs: any(named: 'whereArgs'),
        orderBy: any(named: 'orderBy'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((inv) async {
      final where = inv.namedArguments[#where] as String?;
      final whereArgs = inv.namedArguments[#whereArgs] as List<Object?>?;
      final orderBy = inv.namedArguments[#orderBy] as String?;
      final limit = inv.namedArguments[#limit] as int?;
      var rows = msgTable.values.map((e) => Map<String, Object?>.from(e)).toList();
      if (where == 'conversation_id = ? AND is_sent = 1' &&
          whereArgs != null &&
          whereArgs.isNotEmpty) {
        final cid = whereArgs.first as String;
        rows = rows
            .where((r) => r['conversation_id'] == cid && (r['is_sent'] ?? 1) == 1)
            .toList();
      }
      if (orderBy == 'created_at DESC') {
        rows.sort(
          (a, b) => ((b['created_at'] as String?) ?? '').compareTo(
            (a['created_at'] as String?) ?? '',
          ),
        );
      }
      if (limit != null && rows.length > limit) {
        rows = rows.take(limit).toList();
      }
      return rows;
    });
  });

  test(
    '1. getConversations tự suy luận preview từ messages_local khi last_message_text bị rỗng',
    () async {
      final now = DateTime.now().toUtc();
      convTable['c1'] = {
        'id': 'c1',
        'title': 'HuannLee',
        'is_group': 0,
        'peer_id': 'u2',
        'last_message_text': '',
        'last_message_at': now.subtract(const Duration(minutes: 10)).toIso8601String(),
        'unread_count': 0,
        'permissions_json': '{}',
        'require_approval': 1,
      };
      msgTable['m1'] = {
        'id': 'm1',
        'conversation_id': 'c1',
        'sender_id': 'u2',
        'sender_name': 'HuannLee',
        'content': 'Alo cậu ơi xem giúp mình bài nhé',
        'message_type': 'text',
        'media_urls_json': '[]',
        'is_pinned': 0,
        'pin_category': 'general',
        'is_sent': 1,
        'likes_count': 0,
        'is_liked': 0,
        'created_at': now.toIso8601String(),
      };

      final convs = await dataSource.getConversations();
      expect(convs, hasLength(1));
      expect(convs.first.lastMessageText, 'Alo cậu ơi xem giúp mình bài nhé');
    },
  );

  test(
    '2. upsertConversations không ghi đè mất last_message_text khi bản ghi remote rỗng',
    () async {
      final now = DateTime.now().toUtc();
      convTable['c1'] = {
        'id': 'c1',
        'title': 'HuannLee',
        'is_group': 0,
        'peer_id': 'u2',
        'last_message_text': 'Hẹn gặp ở thư viện VKU nha',
        'last_message_at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
        'unread_count': 0,
        'permissions_json': '{}',
        'require_approval': 1,
      };

      await dataSource.upsertConversations([
        ConversationModel(
          id: 'c1',
          title: 'HuannLee',
          isGroup: false,
          peerId: 'u2',
          lastMessageText: '',
          lastMessageAt: now,
        ),
      ]);

      expect(
        convTable['c1']?['last_message_text'],
        'Hẹn gặp ở thư viện VKU nha',
      );
    },
  );

  test(
    '3. upsertMessages cập nhật last_message_text cho text, ảnh không caption và file',
    () async {
      final now = DateTime.now().toUtc();
      convTable['c1'] = {
        'id': 'c1',
        'title': 'HuannLee',
        'is_group': 0,
        'peer_id': 'u2',
        'last_message_text': '',
        'last_message_at': now.subtract(const Duration(hours: 1)).toIso8601String(),
        'unread_count': 0,
        'permissions_json': '{}',
        'require_approval': 1,
      };
      convTable['c2'] = {
        'id': 'c2',
        'title': 'Nhóm Cross-Platform',
        'is_group': 1,
        'peer_id': null,
        'last_message_text': '',
        'last_message_at': now.subtract(const Duration(hours: 1)).toIso8601String(),
        'unread_count': 1,
        'permissions_json': '{}',
        'require_approval': 1,
      };
      convTable['c3'] = {
        'id': 'c3',
        'title': 'Minh Khoa',
        'is_group': 0,
        'peer_id': 'u3',
        'last_message_text': '',
        'last_message_at': now.subtract(const Duration(hours: 1)).toIso8601String(),
        'unread_count': 0,
        'permissions_json': '{}',
        'require_approval': 1,
      };

      await dataSource.upsertMessages([
        ChatMessageModel(
          id: 'm-text',
          conversationId: 'c1',
          senderId: 'u2',
          senderName: 'HuannLee',
          content: 'Đã gửi báo cáo rồi đó',
          createdAt: now,
        ),
        ChatMessageModel(
          id: 'm-img',
          conversationId: 'c2',
          senderId: 'u2',
          senderName: 'Quang Duy',
          content: '',
          messageType: 'image',
          mediaUrls: const ['img1.jpg', 'img2.jpg'],
          createdAt: now,
        ),
        ChatMessageModel(
          id: 'm-file',
          conversationId: 'c3',
          senderId: 'u3',
          senderName: 'Minh Khoa',
          content: '',
          messageType: 'file',
          fileName: 'DeCuong_UXUI.pdf',
          createdAt: now,
        ),
      ]);

      expect(convTable['c1']?['last_message_text'], 'Đã gửi báo cáo rồi đó');
      expect(convTable['c2']?['last_message_text'], 'Quang Duy: Đã gửi 2 ảnh');
      expect(convTable['c3']?['last_message_text'], 'Đã gửi DeCuong_UXUI.pdf');
    },
  );
}
