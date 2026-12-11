import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../models/feed_models.dart';

abstract class FeedRemoteDataSource {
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
  Future<List<FeedPostModel>> fetchPosts() async {
    if (!_canCallRemote) return const [];
    final uid = _client.auth.currentUser!.id;
    final friendIds = <String>{uid};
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
      final fRows = await _client
          .from('friendships')
          .select('requester_id, addressee_id')
          .eq('status', 'accepted')
          .or('requester_id.eq.$uid,addressee_id.eq.$uid');
      for (final r in fRows as List) {
        final reqId = r['requester_id'] as String?;
        final addrId = r['addressee_id'] as String?;
        if (reqId != null) friendIds.add(reqId);
        if (addrId != null) friendIds.add(addrId);
      }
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

  @override
  Future<List<AppNotificationModel>> fetchNotifications() async {
    if (!_canCallRemote) return const [];
    final uid = _client.auth.currentUser!.id;
    final rows = await _client
        .from('notifications')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(30);
    return (rows as List)
        .map(
          (e) =>
              AppNotificationModel.fromSupabaseJson(e as Map<String, dynamic>),
        )
        .toList();
  }
}
