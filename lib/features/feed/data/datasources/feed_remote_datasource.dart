import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../models/feed_models.dart';

abstract class FeedRemoteDataSource {
  Future<Set<String>> fetchAcceptedFriendIds();
  Future<List<FeedPostModel>> fetchPosts();
  Future<void> upsertPost(FeedPostModel post);
  Future<void> deletePost(String postId);
  Future<void> toggleLikePost({
    required String postId,
    required String userId,
    required bool liked,
  });
  Future<void> toggleSavePost({
    required String postId,
    required String userId,
    required String title,
    required bool saved,
  });
  Future<List<PostCommentModel>> fetchComments(String postId);
  Future<void> addComment(PostCommentModel comment);
  Future<void> updateCommentLikes(String commentId, int likesCount);
  Future<List<AppNotificationModel>> fetchNotifications();
  Future<void> markNotificationReadRemote(String id);
}

class FeedRemoteDataSourceImpl implements FeedRemoteDataSource {
  SupabaseClient get _client => Supabase.instance.client;

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool get _canCallRemote =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentUser != null;

  bool _isUuid(String id) => _uuidRegex.hasMatch(id);

  @override
  Future<void> upsertPost(FeedPostModel post) async {
    if (!_canCallRemote || !_isUuid(post.id) || !_isUuid(post.authorId)) {
      return;
    }
    await _client.from('posts').upsert(post.toSupabasePayload());
  }

  @override
  Future<void> deletePost(String postId) async {
    if (!_canCallRemote || !_isUuid(postId)) return;
    await _client.from('posts').delete().eq('id', postId);
  }

  @override
  Future<void> toggleLikePost({
    required String postId,
    required String userId,
    required bool liked,
  }) async {
    if (!_canCallRemote || !_isUuid(postId) || !_isUuid(userId)) return;
    if (liked) {
      await _client.from('post_likes').upsert(
        {'post_id': postId, 'user_id': userId},
        onConflict: 'post_id,user_id',
      );
    } else {
      await _client
          .from('post_likes')
          .delete()
          .eq('post_id', postId)
          .eq('user_id', userId);
    }
  }

  @override
  Future<void> toggleSavePost({
    required String postId,
    required String userId,
    required String title,
    required bool saved,
  }) async {
    if (!_canCallRemote || !_isUuid(postId) || !_isUuid(userId)) return;
    await _client
        .from('saved_items')
        .delete()
        .eq('user_id', userId)
        .eq('item_type', 'post')
        .eq('reference_id', postId);
    if (saved) {
      await _client.from('saved_items').insert({
        'user_id': userId,
        'item_type': 'post',
        'reference_id': postId,
        'title': title.length > 80 ? '${title.substring(0, 80)}...' : title,
        'subtitle': 'Bài viết trên Bảng tin CapGo',
      });
    }
  }

  @override
  Future<Set<String>> fetchAcceptedFriendIds() async {
    if (!_canCallRemote) return const {};
    final uid = _client.auth.currentUser!.id;
    final ids = <String>{};
    try {
      final fRows = await _client
          .from('friendships')
          .select('requester_id, addressee_id')
          .eq('status', 'accepted')
          .or('requester_id.eq.$uid,addressee_id.eq.$uid');
      for (final r in fRows as List) {
        final reqId = r['requester_id'] as String?;
        final addrId = r['addressee_id'] as String?;
        if (reqId != null && reqId != uid) ids.add(reqId);
        if (addrId != null && addrId != uid) ids.add(addrId);
      }
    } catch (_) {}
    return ids;
  }

  @override
  Future<List<FeedPostModel>> fetchPosts() async {
    if (!_canCallRemote) return const [];
    final uid = _client.auth.currentUser!.id;
    final friendIds = <String>{uid, ...await fetchAcceptedFriendIds()};
    final savedPostIds = <String>{};
    var myClass = '';

    try {
      final meRow = await _client
          .from('profiles')
          .select('class_name')
          .eq('id', uid)
          .maybeSingle();
      myClass = (meRow?['class_name'] as String? ?? '').trim().toLowerCase();
    } catch (_) {}

    try {
      final sRows = await _client
          .from('saved_items')
          .select('reference_id')
          .eq('user_id', uid)
          .eq('item_type', 'post');
      for (final r in sRows as List) {
        final refId = r['reference_id'] as String?;
        if (refId != null) savedPostIds.add(refId);
      }
    } catch (_) {}

    List<dynamic> rawRows;
    try {
      rawRows = await _client
          .from('posts')
          .select(
            '*, profiles(full_name, class_name), post_likes(user_id), post_comments(id)',
          )
          .order('created_at', ascending: false)
          .limit(50) as List<dynamic>;
    } catch (_) {
      try {
        rawRows = await _client
            .from('posts')
            .select('*, profiles(full_name, class_name)')
            .order('created_at', ascending: false)
            .limit(50) as List<dynamic>;
      } catch (_) {
        rawRows = await _client
            .from('posts')
            .select()
            .order('created_at', ascending: false)
            .limit(50) as List<dynamic>;
      }
    }

    final results = <FeedPostModel>[];
    for (final raw in rawRows) {
      final json = raw as Map<String, dynamic>;
      final post = FeedPostModel.fromSupabaseJson(
        json,
        currentUserId: uid,
        savedPostIds: savedPostIds,
      );
      final profile = json['profiles'] as Map<String, dynamic>?;
      final authorClass =
          (profile?['class_name'] as String? ?? '').trim().toLowerCase();

      final isAllowed = post.authorId == uid ||
          post.visibility == 'public' ||
          friendIds.contains(post.authorId) ||
          (post.visibility == 'class' &&
              (myClass.isEmpty || authorClass.isEmpty || myClass == authorClass));

      if (isAllowed) {
        results.add(post);
      }
    }
    return results;
  }

  @override
  Future<List<PostCommentModel>> fetchComments(String postId) async {
    if (!_canCallRemote || !_isUuid(postId)) return const [];
    List<dynamic> rows;
    try {
      rows = await _client
          .from('post_comments')
          .select('*, profiles(full_name)')
          .eq('post_id', postId)
          .order('created_at', ascending: true) as List<dynamic>;
    } catch (_) {
      rows = await _client
          .from('post_comments')
          .select()
          .eq('post_id', postId)
          .order('created_at', ascending: true) as List<dynamic>;
    }
    return rows
        .map((e) => PostCommentModel.fromSupabaseJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> addComment(PostCommentModel comment) async {
    if (!_canCallRemote ||
        !_isUuid(comment.id) ||
        !_isUuid(comment.postId) ||
        !_isUuid(comment.authorId)) {
      return;
    }
    await _client.from('post_comments').upsert(comment.toSupabasePayload());
  }

  @override
  Future<void> updateCommentLikes(String commentId, int likesCount) async {
    if (!_canCallRemote || !_isUuid(commentId)) return;
    await _client
        .from('post_comments')
        .update({'likes_count': likesCount}).eq('id', commentId);
  }

  Future<Map<String, String>> _fetchActorNames(Iterable<String> userIds) async {
    final ids = userIds.where(_isUuid).toSet().toList();
    if (ids.isEmpty) return const {};
    try {
      final rows = await _client
          .from('profiles')
          .select('id, full_name')
          .inFilter('id', ids);
      final map = <String, String>{};
      for (final r in (rows as List)) {
        final m = r as Map<String, dynamic>;
        final id = m['id'] as String?;
        final name = m['full_name'] as String?;
        if (id != null && name != null && name.isNotEmpty) {
          map[id] = name;
        }
      }
      return map;
    } catch (_) {
      return const {};
    }
  }

  String _snippet(String text, {int maxLen = 72}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 'Bài viết trên Bảng tin CapGo';
    if (trimmed.length <= maxLen) return trimmed;
    return '${trimmed.substring(0, maxLen)}...';
  }

  @override
  Future<List<AppNotificationModel>> fetchNotifications() async {
    if (!_canCallRemote) return const [];
    final uid = _client.auth.currentUser!.id;
    final byId = <String, AppNotificationModel>{};

    // 1. Thông báo lưu trực tiếp trong bảng notifications
    try {
      final rows = await _client
          .from('notifications')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(30);
      for (final raw in (rows as List)) {
        final n =
            AppNotificationModel.fromSupabaseJson(raw as Map<String, dynamic>);
        byId[n.id] = n;
      }
    } catch (_) {}

    // 2. Tương tác (Thả tim & Bình luận) trên các bài viết của chính mình
    final myPosts = <String, String>{};
    try {
      final pRows = await _client
          .from('posts')
          .select('id, content')
          .eq('author_id', uid)
          .limit(50);
      for (final raw in (pRows as List)) {
        final m = raw as Map<String, dynamic>;
        final id = m['id'] as String?;
        if (id != null) {
          myPosts[id] = (m['content'] as String?) ?? '';
        }
      }
    } catch (_) {}

    final myPostIds = myPosts.keys.toList();
    if (myPostIds.isNotEmpty) {
      try {
        final likeRows = (await _client
                .from('post_likes')
                .select('id, post_id, user_id, created_at')
                .inFilter('post_id', myPostIds)
                .neq('user_id', uid)
                .order('created_at', ascending: false)
                .limit(30) as List)
            .cast<Map<String, dynamic>>();
        final actors = await _fetchActorNames(
          likeRows.map((r) => (r['user_id'] as String?) ?? ''),
        );
        for (final row in likeRows) {
          final likeId = row['id'] as String? ?? '';
          final postId = row['post_id'] as String? ?? '';
          final actorId = row['user_id'] as String? ?? '';
          final actorName = actors[actorId] ?? 'Sinh viên VKU';
          final id = 'notif-like-$likeId';
          byId[id] = AppNotificationModel(
            id: id,
            type: 'like',
            title: '$actorName đã thích bài viết của bạn',
            body: _snippet(myPosts[postId] ?? ''),
            targetRoute: '/feed/comments/$postId',
            targetId: postId,
            isRead: false,
            createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')
                    ?.toLocal() ??
                DateTime.now(),
          );
        }
      } catch (_) {}

      try {
        final commentRows = (await _client
                .from('post_comments')
                .select('id, post_id, author_id, content, created_at')
                .inFilter('post_id', myPostIds)
                .neq('author_id', uid)
                .order('created_at', ascending: false)
                .limit(30) as List)
            .cast<Map<String, dynamic>>();
        final actors = await _fetchActorNames(
          commentRows.map((r) => (r['author_id'] as String?) ?? ''),
        );
        for (final row in commentRows) {
          final commentId = row['id'] as String? ?? '';
          final postId = row['post_id'] as String? ?? '';
          final actorId = row['author_id'] as String? ?? '';
          final actorName = actors[actorId] ?? 'Sinh viên VKU';
          final id = 'notif-comment-$commentId';
          byId[id] = AppNotificationModel(
            id: id,
            type: 'comment',
            title: '$actorName đã bình luận bài viết của bạn',
            body: _snippet((row['content'] as String?) ?? ''),
            targetRoute: '/feed/comments/$postId',
            targetId: postId,
            isRead: false,
            createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')
                    ?.toLocal() ??
                DateTime.now(),
          );
        }
      } catch (_) {}
    }

    // 3. Lời mời kết bạn đang chờ phản hồi
    try {
      final reqRows = (await _client
              .from('friendships')
              .select('id, requester_id, created_at')
              .eq('addressee_id', uid)
              .eq('status', 'pending')
              .order('created_at', ascending: false)
              .limit(20) as List)
          .cast<Map<String, dynamic>>();
      final actors = await _fetchActorNames(
        reqRows.map((r) => (r['requester_id'] as String?) ?? ''),
      );
      for (final row in reqRows) {
        final reqId = row['id'] as String? ?? '';
        final actorId = row['requester_id'] as String? ?? '';
        final actorName = actors[actorId] ?? 'Bạn học VKU';
        final id = 'notif-friend-$reqId';
        byId[id] = AppNotificationModel(
          id: id,
          type: 'friend_request',
          title: '$actorName đã gửi lời mời kết bạn',
          body: 'Bấm để xem và chấp nhận lời mời kết bạn.',
          targetRoute: '/chat/friends',
          targetId: actorId,
          isRead: false,
          createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')
                  ?.toLocal() ??
              DateTime.now(),
        );
      }
    } catch (_) {}

    // 4. Tin nhắn mới từ người khác
    try {
      final memberRows = await _client
          .from('conversation_members')
          .select('conversation_id')
          .eq('user_id', uid);
      final convIds = (memberRows as List)
          .map((r) => (r as Map<String, dynamic>)['conversation_id'] as String?)
          .whereType<String>()
          .where(_isUuid)
          .toList();
      if (convIds.isNotEmpty) {
        final msgRows = (await _client
                .from('messages')
                .select('id, conversation_id, sender_id, content, created_at')
                .inFilter('conversation_id', convIds)
                .neq('sender_id', uid)
                .order('created_at', ascending: false)
                .limit(15) as List)
            .cast<Map<String, dynamic>>();
        final actors = await _fetchActorNames(
          msgRows.map((r) => (r['sender_id'] as String?) ?? ''),
        );
        for (final row in msgRows) {
          final msgId = row['id'] as String? ?? '';
          final convId = row['conversation_id'] as String? ?? '';
          final senderId = row['sender_id'] as String? ?? '';
          final senderName = actors[senderId] ?? 'Bạn học VKU';
          final id = 'notif-msg-$msgId';
          byId[id] = AppNotificationModel(
            id: id,
            type: 'message',
            title: 'Tin nhắn mới từ $senderName',
            body: _snippet((row['content'] as String?) ?? 'Đã gửi một tệp đính kèm'),
            targetRoute: '/chat/room/$convId',
            targetId: convId,
            isRead: false,
            createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')
                    ?.toLocal() ??
                DateTime.now(),
          );
        }
      }
    } catch (_) {}

    final sorted = byId.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  @override
  Future<void> markNotificationReadRemote(String id) async {
    if (!_canCallRemote || !_isUuid(id)) return;
    await _client
        .from('notifications')
        .update({'is_read': true}).eq('id', id);
  }
}
