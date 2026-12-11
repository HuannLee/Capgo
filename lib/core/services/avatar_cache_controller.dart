import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../constants/env_config.dart';

/// Cache ảnh đại diện của toàn bộ sinh viên VKU từ Supabase `profiles` để hiển thị liên tài khoản.
class AvatarCacheController extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    final user = ref.watch(
      authControllerProvider.select((s) => s.user),
    );
    final initial = <String, String>{};
    if (user != null &&
        user.avatarUrl != null &&
        user.avatarUrl!.trim().isNotEmpty) {
      initial[user.id] = user.avatarUrl!.trim();
    }
    if (user != null && EnvConfig.isSupabaseConfigured) {
      Future.microtask(refreshAll);
    }
    return initial;
  }

  static bool _isRemoteOrDataUri(String value) =>
      value.startsWith('http://') ||
      value.startsWith('https://') ||
      value.startsWith('data:image/');

  Future<void> refreshAll() async {
    if (!EnvConfig.isSupabaseConfigured) return;
    try {
      final client = Supabase.instance.client;
      final currentUser = client.auth.currentUser;
      if (currentUser == null) return;

      final rows = await client
          .from('profiles')
          .select('id, avatar_url')
          .not('avatar_url', 'is', null)
          .limit(200);

      final nextMap = <String, String>{};
      for (final raw in (rows as List)) {
        final row = raw as Map<String, dynamic>;
        final id = row['id'] as String?;
        final rawAvatar = (row['avatar_url'] as String?)?.trim();
        if (id == null || rawAvatar == null || rawAvatar.isEmpty) continue;
        // Chỉ hiển thị ảnh từ URL/Data URI cho tài khoản khác (bỏ qua path cục bộ máy khác)
        if (_isRemoteOrDataUri(rawAvatar) || id == currentUser.id) {
          nextMap[id] = rawAvatar;
        }
      }
      state = nextMap;
    } catch (_) {
      // Giữ cache hiện tại nếu mất mạng hoặc chưa khởi tạo Supabase
    }
  }

  void put(String userId, String? avatarUrl) {
    final next = Map<String, String>.from(state);
    final cleaned = avatarUrl?.trim();
    if (cleaned == null || cleaned.isEmpty) {
      next.remove(userId);
    } else {
      next[userId] = cleaned;
    }
    state = next;
  }
}

final avatarCacheProvider =
    NotifierProvider<AvatarCacheController, Map<String, String>>(
  AvatarCacheController.new,
);
