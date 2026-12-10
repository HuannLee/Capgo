import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../models/feed_models.dart';

abstract class FeedRemoteDataSource {
  Future<List<FeedPostModel>> fetchPosts();
  Future<List<AppNotificationModel>> fetchNotifications();
}

class FeedRemoteDataSourceImpl implements FeedRemoteDataSource {
  SupabaseClient get _client => Supabase.instance.client;

  bool get _canCallRemote =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentUser != null;

  @override
  Future<List<FeedPostModel>> fetchPosts() async {
    if (!_canCallRemote) return const [];
    final rows = await _client
        .from('posts')
        .select('*, profiles(full_name)')
        .order('created_at', ascending: false)
        .limit(30);
    return (rows as List)
        .map((e) => FeedPostModel.fromSupabaseJson(e as Map<String, dynamic>))
        .toList();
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
