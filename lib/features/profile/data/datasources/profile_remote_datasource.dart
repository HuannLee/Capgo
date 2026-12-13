import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/env_config.dart';
import '../../../../core/constants/vku_constants.dart';
import '../../domain/entities/profile_entities.dart';

abstract class ProfileRemoteDataSource {
  Future<ExtendedUserProfile?> fetchProfile(String userId);
  Future<void> upsertProfile(ExtendedUserProfile profile);
  Future<void> updateAvatar(String userId, String? avatarUrl);
  Future<List<SavedItem>> fetchSavedItems(String userId);
  Future<void> upsertSavedItem(SavedItem item);
  Future<void> deleteSavedItem(String userId, String itemId);
  Future<List<BlockedUserItem>> fetchBlockedUsers(String userId);
  Future<void> deleteBlockedUser(String userId, String blockId);
}

class ProfileRemoteDataSourceImpl implements ProfileRemoteDataSource {
  SupabaseClient get _client => Supabase.instance.client;

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool _isUuid(String id) => _uuidRegex.hasMatch(id);

  bool get _canCallRemote =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentUser != null;

  @override
  Future<ExtendedUserProfile?> fetchProfile(String userId) async {
    if (!_canCallRemote || !_isUuid(userId)) return null;
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;

    final email = (row['email'] as String?) ??
        _client.auth.currentUser?.email ??
        'student@vku.udn.vn';
    final rawPrivacy = row['privacy_settings'];
    final rawNotifs = row['notification_settings'];

    return ExtendedUserProfile(
      id: (row['id'] as String?) ?? userId,
      fullName: (row['full_name'] as String?) ?? 'Sinh viên CapGo',
      username: (row['username'] as String?) ?? email.split('@').first,
      email: email,
      studentId: (row['student_id'] as String?) ?? 'SV240001',
      className: (row['class_name'] as String?) ?? 'CNTT 24A',
      major: (row['major'] as String?) ?? 'Công nghệ thông tin',
      cohort: (row['cohort'] as String?) ?? '2024 – 2028',
      university:
          (row['university'] as String?) ?? VkuConstants.universityName,
      bio: (row['bio'] as String?) ?? 'Học cùng nhau, tiến bộ mỗi ngày.',
      avatarUrl: row['avatar_url'] as String?,
      themeMode: (row['theme_mode'] as String?) ?? 'light',
      fontScale: (row['font_scale'] as String?) ?? 'medium',
      reduceMotion: (row['reduce_motion'] as bool?) ?? false,
      language: (row['language'] as String?) ?? 'vi',
      privacySettings: rawPrivacy is Map<String, dynamic>
          ? PrivacySettings.fromJson(rawPrivacy)
          : const PrivacySettings(),
      notificationSettings: rawNotifs is Map<String, dynamic>
          ? NotificationSettings.fromJson(rawNotifs)
          : const NotificationSettings(),
    );
  }

  @override
  Future<void> upsertProfile(ExtendedUserProfile profile) async {
    if (!_canCallRemote ||
        !_isUuid(profile.id) ||
        _client.auth.currentUser?.id != profile.id) {
      return;
    }
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final updateData = <String, dynamic>{
      'full_name': profile.fullName,
      'email': profile.email,
      'student_id': profile.studentId,
      'class_name': profile.className,
      'major': profile.major,
      'cohort': profile.cohort,
      'university': profile.university,
      'bio': profile.bio,
      'avatar_url': profile.avatarUrl,
      'theme_mode': profile.themeMode,
      'font_scale': profile.fontScale,
      'reduce_motion': profile.reduceMotion,
      'language': profile.language,
      'privacy_settings': profile.privacySettings.toJson(),
      'notification_settings': profile.notificationSettings.toJson(),
      'updated_at': nowIso,
    };
    final updated = await _client
        .from('profiles')
        .update(updateData)
        .eq('id', profile.id)
        .select('id');
    if ((updated as List).isEmpty) {
      await _client.from('profiles').upsert({
        'id': profile.id,
        'username': profile.username.trim().isEmpty ? null : profile.username,
        ...updateData,
      });
    }
  }

  @override
  Future<void> updateAvatar(String userId, String? avatarUrl) async {
    if (!_canCallRemote ||
        !_isUuid(userId) ||
        _client.auth.currentUser?.id != userId) {
      return;
    }
    await _client.from('profiles').update({
      'avatar_url': avatarUrl,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', userId);
  }

  @override
  Future<List<SavedItem>> fetchSavedItems(String userId) async {
    if (!_canCallRemote || !_isUuid(userId)) return const [];
    final rows = await _client
        .from('saved_items')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return (rows as List).map((raw) {
      final row = raw as Map<String, dynamic>;
      return SavedItem(
        id: row['id'] as String,
        userId: (row['user_id'] as String?) ?? userId,
        itemType: (row['item_type'] as String?) ?? 'post',
        referenceId: row['reference_id'] as String?,
        title: (row['title'] as String?) ?? '',
        subtitle: (row['subtitle'] as String?) ?? '',
        url: row['url'] as String?,
        createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')
                ?.toLocal() ??
            DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> upsertSavedItem(SavedItem item) async {
    if (!_canCallRemote || !_isUuid(item.id) || !_isUuid(item.userId)) return;
    await _client.from('saved_items').upsert({
      'id': item.id,
      'user_id': item.userId,
      'item_type': item.itemType,
      'reference_id':
          item.referenceId != null && _isUuid(item.referenceId!)
              ? item.referenceId
              : null,
      'title': item.title,
      'subtitle': item.subtitle.isEmpty ? null : item.subtitle,
      'url': item.url,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> deleteSavedItem(String userId, String itemId) async {
    if (!_canCallRemote || !_isUuid(userId)) return;
    if (itemId.startsWith('saved-post-')) {
      final postId = itemId.replaceFirst('saved-post-', '');
      if (_isUuid(postId)) {
        await _client
            .from('saved_items')
            .delete()
            .eq('user_id', userId)
            .eq('item_type', 'post')
            .eq('reference_id', postId);
      }
      return;
    }
    if (!_isUuid(itemId)) return;
    await _client
        .from('saved_items')
        .delete()
        .eq('user_id', userId)
        .eq('id', itemId);
  }

  @override
  Future<List<BlockedUserItem>> fetchBlockedUsers(String userId) async {
    if (!_canCallRemote || !_isUuid(userId)) return const [];
    final rows = await _client
        .from('blocked_users')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    final list = (rows as List).cast<Map<String, dynamic>>();
    if (list.isEmpty) return const [];

    final targetIds = list
        .map((r) => r['blocked_user_id'] as String?)
        .whereType<String>()
        .where(_isUuid)
        .toSet()
        .toList();
    final nameMap = <String, Map<String, dynamic>>{};
    if (targetIds.isNotEmpty) {
      try {
        final profiles = await _client
            .from('profiles')
            .select('id, full_name, username')
            .inFilter('id', targetIds);
        for (final p in (profiles as List)) {
          final m = p as Map<String, dynamic>;
          nameMap[m['id'] as String] = m;
        }
      } catch (_) {}
    }

    return list.map((row) {
      final blockedId = row['blocked_user_id'] as String? ?? '';
      final p = nameMap[blockedId];
      return BlockedUserItem(
        id: row['id'] as String,
        userId: userId,
        blockedUserId: blockedId,
        blockedName: (p?['full_name'] as String?) ?? 'Sinh viên VKU',
        blockedUsername: (p?['username'] as String?) ?? '',
        createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')
                ?.toLocal() ??
            DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> deleteBlockedUser(String userId, String blockId) async {
    if (!_canCallRemote || !_isUuid(userId) || !_isUuid(blockId)) return;
    await _client
        .from('blocked_users')
        .delete()
        .eq('user_id', userId)
        .eq('id', blockId);
  }
}
