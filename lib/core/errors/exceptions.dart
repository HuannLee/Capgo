class ServerException implements Exception {
  final String message;
  const ServerException([this.message = 'Lỗi kết nối máy chủ.']);
}

class CacheException implements Exception {
  final String message;
  const CacheException([this.message = 'Lỗi đọc/ghi dữ liệu cục bộ.']);
}

class AuthException implements Exception {
  final String message;
  final String? code;
  const AuthException([
    this.message = 'Xác thực tài khoản thất bại.',
    this.code,
  ]);
}
