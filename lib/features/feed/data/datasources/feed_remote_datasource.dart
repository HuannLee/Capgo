import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../models/feed_models.dart';

abstract class FeedRemoteDataSource {
  Future<List<FeedPostModel>> fetchPosts();
  Future<void> upsertPost(FeedPostModel post);
  Future<List<AppNotificationModel>> fetchNotifications();
}

class FeedRemoteDataSourceImpl implements FeedRemoteDataSource {
  SupabaseClient get _client => Supabase.instance.client;

  bool get _canCallRemote =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentUser != null;

  @override
  Future<void> upsertPost(FeedPostModel post) async {
    if (!_canCallRemote) return;
    await _client.from('posts').upsert(post.toSupabasePayload());
  }

  @override
  Future<List<FeedPostModel>> fetchPosts() async {
    if (!_canCallRemote) return const [];
    final uid = _client.auth.currentUser!.id;
    final friendIds = <String>{uid};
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
    } catch (_) {
      // Nếu chưa truy vấn được friendships thì vẫn giữ bài của chính mình + bài công khai + cùng lớp
    }

    List<dynamic> rawRows;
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

    final results = <FeedPostModel>[];
    for (final raw in rawRows) {
      final json = raw as Map<String, dynamic>;
      final post = FeedPostModel.fromSupabaseJson(json);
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
