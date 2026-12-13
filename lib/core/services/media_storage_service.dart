import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/env_config.dart';

/// Dịch vụ tải ảnh lên Supabase Storage (kèm fallback Data URI nhỏ gọn cho ảnh đại diện/bài viết).
class MediaStorageService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<String?> uploadImage({
    required String localPath,
    required String bucket,
    required String userId,
    String? filePrefix,
    bool fallbackBase64DataUri = true,
    int maxFallbackBytes = 180000,
  }) async {
    final trimmed = localPath.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('data:image/')) {
      return trimmed;
    }
    if (kIsWeb) return trimmed;

    final file = File(trimmed);
    if (!await file.exists()) return trimmed;

    final bytes = await file.readAsBytes();
    final lower = trimmed.toLowerCase();
    final ext = lower.endsWith('.png')
        ? 'png'
        : (lower.endsWith('.webp') ? 'webp' : 'jpg');
    final mimeType = switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };

    if (EnvConfig.isSupabaseConfigured && _client.auth.currentUser != null) {
      final folder = userId.trim().isEmpty
          ? _client.auth.currentUser!.id
          : userId.trim();
      final prefix = (filePrefix ?? 'img').trim();
      final objectPath =
          '$folder/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      try {
        await _client.storage.from(bucket).uploadBinary(
              objectPath,
              bytes,
              fileOptions: FileOptions(contentType: mimeType, upsert: true),
            );
        return _client.storage.from(bucket).getPublicUrl(objectPath);
      } catch (_) {
        // Fallback sang base64 Data URI nếu Storage bucket chưa bật RLS
      }
    }

    if (fallbackBase64DataUri && bytes.length <= maxFallbackBytes) {
      return 'data:$mimeType;base64,${base64Encode(bytes)}';
    }
    return trimmed;
  }
}
