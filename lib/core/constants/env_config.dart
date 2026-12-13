/// Cấu hình môi trường đọc từ `--dart-define-from-file=config/dev.json`.
abstract final class EnvConfig {
  static const String _rawSupabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Tự động chuẩn hóa về đúng root URL (`https://<project>.supabase.co`),
  /// tránh lỗi 404 nếu người dùng lỡ dán URL có kèm `/rest/v1/` hoặc `/auth/v1/`.
  static String get supabaseUrl {
    final trimmed = _rawSupabaseUrl.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      return '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
    }
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }

  static bool get isSupabaseConfigured =>
      supabaseUrl.startsWith('https://') &&
      !supabaseUrl.contains('YOUR_PROJECT_ID') &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.contains('YOUR_SUPABASE_ANON_KEY');
}
