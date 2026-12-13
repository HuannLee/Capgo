import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../../domain/entities/community_entities.dart';

abstract class CommunityRemoteDataSource {
  Future<List<LostFoundItemEntity>> fetchLostFound();
  Future<void> upsertLostFound(LostFoundItemEntity item);
  Future<void> markLostFoundResolved(String itemId);
}

class CommunityRemoteDataSourceImpl implements CommunityRemoteDataSource {
  SupabaseClient get _client => Supabase.instance.client;

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool get _canCallRemote =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentUser != null;

  bool _isUuid(String id) => _uuidRegex.hasMatch(id);

  @override
  Future<List<LostFoundItemEntity>> fetchLostFound() async {
    if (!_canCallRemote) return const [];
    List<dynamic> rows;
    try {
      rows = await _client
          .from('lost_found_items')
          .select('*, profiles(full_name)')
          .order('occurred_at', ascending: false)
          .limit(50) as List<dynamic>;
    } catch (_) {
      rows = await _client
          .from('lost_found_items')
          .select()
          .order('occurred_at', ascending: false)
          .limit(50) as List<dynamic>;
    }

    return rows.map((raw) {
      final r = raw as Map<String, dynamic>;
      final prof = r['profiles'] as Map<String, dynamic>?;
      return LostFoundItemEntity(
        id: r['id'] as String,
        userId: (r['user_id'] as String?) ?? '',
        authorName: (prof?['full_name'] as String?) ?? 'Sinh viên VKU',
        itemType: (r['item_type'] as String?) ?? 'lost',
        title: (r['title'] as String?) ?? '',
        location: (r['location'] as String?) ?? '',
        occurredAt: DateTime.tryParse((r['occurred_at'] as String?) ?? '')
                ?.toLocal() ??
            DateTime.now(),
        description: (r['description'] as String?) ?? '',
        imageUrl: r['image_url'] as String?,
        isResolved: (r['is_resolved'] as bool?) ?? false,
      );
    }).toList();
  }

  @override
  Future<void> upsertLostFound(LostFoundItemEntity item) async {
    if (!_canCallRemote || !_isUuid(item.id) || !_isUuid(item.userId)) {
      return;
    }
    await _client.from('lost_found_items').upsert({
      'id': item.id,
      'user_id': item.userId,
      'item_type': item.itemType,
      'title': item.title,
      'location': item.location,
      'occurred_at': item.occurredAt.toUtc().toIso8601String(),
      'description': item.description,
      'image_url': item.imageUrl,
      'is_resolved': item.isResolved,
    });
  }

  @override
  Future<void> markLostFoundResolved(String itemId) async {
    if (!_canCallRemote || !_isUuid(itemId)) return;
    await _client
        .from('lost_found_items')
        .update({'is_resolved': true}).eq('id', itemId);
  }
}
