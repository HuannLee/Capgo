import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../constants/app_colors.dart';
import '../services/avatar_cache_controller.dart';

Uint8List? _decodeDataUriBytes(String source) {
  if (!source.startsWith('data:image/')) return null;
  final commaIndex = source.indexOf(',');
  if (commaIndex < 0 || commaIndex + 1 >= source.length) return null;
  try {
    return base64Decode(source.substring(commaIndex + 1));
  } catch (_) {
    return null;
  }
}

/// Tạo [ImageProvider] từ URL mạng, base64 Data URI hoặc đường dẫn file cục bộ.
ImageProvider? capGoImageProvider(String? source) {
  final raw = source?.trim();
  if (raw == null || raw.isEmpty) return null;

  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    return NetworkImage(raw);
  }
  if (raw.startsWith('data:image/')) {
    final bytes = _decodeDataUriBytes(raw);
    if (bytes != null && bytes.isNotEmpty) {
      return MemoryImage(bytes);
    }
    return null;
  }
  if (!kIsWeb) {
    final file = File(raw);
    if (file.existsSync()) {
      return FileImage(file);
    }
  }
  return null;
}

/// Hiển thị ảnh từ URL mạng, base64 Data URI hoặc file cục bộ an toàn trên mọi nền tảng.
Widget capGoImage(
  String source, {
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
  Widget? errorWidget,
}) {
  final raw = source.trim();
  final fallback = errorWidget ??
      Container(
        width: width,
        height: height,
        color: AppColors.bgWarm,
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_not_supported_outlined,
          color: AppColors.textHint,
        ),
      );

  if (raw.isEmpty) return fallback;

  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    return Image.network(
      raw,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  if (raw.startsWith('data:image/')) {
    final bytes = _decodeDataUriBytes(raw);
    if (bytes == null || bytes.isEmpty) return fallback;
    return Image.memory(
      bytes,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  if (!kIsWeb) {
    final file = File(raw);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }
  }

  return fallback;
}

/// Avatar chuẩn Paper & Coffee hỗ trợ ảnh mạng, base64 Data URI, file cục bộ và chữ cái đầu.
class UserAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String fallbackName;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? fontSize;

  const UserAvatar({
    super.key,
    required this.avatarUrl,
    required this.fallbackName,
    this.radius = 20,
    this.backgroundColor,
    this.foregroundColor,
    this.fontSize,
  });

  String _computeInitial() {
    final trimmed = fallbackName.trim();
    if (trimmed.isEmpty) return 'C';
    return trimmed[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = capGoImageProvider(avatarUrl);
    final bg = backgroundColor ??
        (isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm);
    final fg =
        foregroundColor ?? (isDark ? AppColors.darkPrimary : AppColors.primary);

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      backgroundImage: provider,
      child: provider == null
          ? Text(
              _computeInitial(),
              style: TextStyle(
                fontSize: fontSize ?? (radius * 0.72),
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            )
          : null,
    );
  }
}

/// Avatar tự đồng bộ theo [userId] từ [avatarCacheProvider] và phiên đăng nhập hiện tại.
class LiveUserAvatar extends ConsumerWidget {
  final String? userId;
  final String? avatarUrl;
  final String fallbackName;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? fontSize;

  const LiveUserAvatar({
    super.key,
    required this.userId,
    this.avatarUrl,
    required this.fallbackName,
    this.radius = 20,
    this.backgroundColor,
    this.foregroundColor,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = userId?.trim();
    final cached = uid != null && uid.isNotEmpty
        ? ref.watch(avatarCacheProvider.select((m) => m[uid]))
        : null;
    final authUser = ref.watch(authControllerProvider.select((s) => s.user));
    final ownUrl =
        (uid != null && authUser != null && authUser.id == uid)
            ? authUser.avatarUrl
            : null;

    final effectiveUrl = (avatarUrl != null && avatarUrl!.trim().isNotEmpty)
        ? avatarUrl!.trim()
        : ((cached != null && cached.isNotEmpty) ? cached : ownUrl);

    return UserAvatar(
      avatarUrl: effectiveUrl,
      fallbackName: fallbackName,
      radius: radius,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      fontSize: fontSize,
    );
  }
}
