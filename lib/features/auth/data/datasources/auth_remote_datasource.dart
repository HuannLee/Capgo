import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../../core/constants/env_config.dart';
import '../../../../core/constants/vku_constants.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/user_profile_model.dart';

abstract class AuthRemoteDataSource {
  bool get hasActiveSession;
  Future<UserProfileModel> login(String email, String password);
  Future<UserProfileModel> register({
    required String fullName,
    required String studentId,
    required String className,
    String major = 'Công nghệ thông tin',
    String university = VkuConstants.universityName,
    required String email,
    required String password,
  });
  Future<void> seedDemoDataIfNeeded();
  Future<void> resetPassword(String email);
  Future<void> logout();
  Future<void> deleteAccount();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  sb.SupabaseClient get _client => sb.Supabase.instance.client;

  @override
  bool get hasActiveSession =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentSession != null;

  AuthException _mapAuthException(sb.AuthException e) {
    final code = e is sb.AuthApiException ? e.code : null;
    final statusCode = e is sb.AuthApiException ? e.statusCode : e.statusCode;
    final msgLower = e.message.toLowerCase();

    if (code == 'email_not_confirmed' ||
        msgLower.contains('email not confirmed')) {
      return const AuthException(
        'Email chưa được xác nhận trên Supabase. Hãy mở email xác nhận hoặc tắt "Confirm email" trong Supabase Auth → Providers → Email.',
        'email_not_confirmed',
      );
    }
    if (code == 'invalid_credentials' ||
        msgLower.contains('invalid login credentials')) {
      return const AuthException(
        'Email hoặc mật khẩu chưa đúng. Vui lòng kiểm tra lại (chú ý chữ hoa/thường và dấu cách).',
        'invalid_credentials',
      );
    }
    if (code == 'user_already_exists' ||
        msgLower.contains('already registered') ||
        msgLower.contains('already exists')) {
      return const AuthException(
        'Email này đã được đăng ký trước đó. Hãy quay lại màn hình Đăng nhập.',
        'user_already_exists',
      );
    }
    if (code == 'weak_password') {
      return const AuthException(
        'Mật khẩu quá yếu. Vui lòng chọn mật khẩu từ 8 ký tự trở lên.',
        'weak_password',
      );
    }
    if (code == 'over_request_rate_limit' ||
        code == 'over_email_send_rate_limit' ||
        statusCode == '429') {
      return const AuthException(
        'Bạn thử quá nhiều lần, vui lòng chờ vài giây rồi thử lại.',
        'rate_limit',
      );
    }
    return AuthException(
      'Lỗi xác thực Supabase (${code ?? statusCode ?? 'auth'}): ${e.message}',
      code,
    );
  }

  @override
  bool get hasActiveSession =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentSession != null;

  @override
  Future<UserProfileModel> login(String email, String password) async {
    if (!EnvConfig.isSupabaseConfigured) {
      throw const ServerException('Chưa cấu hình Supabase URL/Key.');
    }
    final normalizedEmail = email.trim().toLowerCase();
    final sb.AuthResponse res;
    try {
      res = await _client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );
    } on sb.AuthException catch (e) {
      throw _mapAuthException(e);
    } catch (e) {
      throw ServerException('Không thể kết nối máy chủ Supabase: $e');
    }

    final user = res.user;
    if (user == null) {
      throw const AuthException(
        'Email hoặc mật khẩu chưa đúng.',
        'invalid_credentials',
      );
    }

    // Tách riêng truy vấn bảng profiles để lỗi PostgREST/RLS không làm hỏng phiên đăng nhập.
    try {
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (row != null) {
        final merged = Map<String, dynamic>.from(row);
        merged['email'] = (merged['email'] as String?) ?? normalizedEmail;
        return UserProfileModel.fromJson(merged);
      }
    } catch (_) {
      // Fallback sang userMetadata bên dưới nếu profiles chưa sẵn sàng hoặc bị chặn RLS
    }

    return UserProfileModel(
      id: user.id,
      fullName: (user.userMetadata?['full_name'] as String?) ?? 'Nguyễn An',
      username: normalizedEmail.split('@').first,
      email: normalizedEmail,
      studentId: (user.userMetadata?['student_id'] as String?) ?? 'SV240001',
      className: (user.userMetadata?['class_name'] as String?) ?? 'CNTT 24A',
      major:
          (user.userMetadata?['major'] as String?) ?? 'Công nghệ thông tin',
      university: (user.userMetadata?['university'] as String?) ??
          VkuConstants.universityName,
    );
  }

  @override
  Future<UserProfileModel> register({
    required String fullName,
    required String studentId,
    required String className,
    String major = 'Công nghệ thông tin',
    String university = VkuConstants.universityName,
    required String email,
    required String password,
  }) async {
    if (!EnvConfig.isSupabaseConfigured) {
      throw const ServerException('Chưa cấu hình Supabase URL/Key.');
    }
    final normalizedEmail = email.trim().toLowerCase();
    final sb.AuthResponse res;
    try {
      res = await _client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: {
          'full_name': fullName,
          'student_id': studentId,
          'class_name': className,
          'major': major,
          'university': university,
        },
      );
    } on sb.AuthException catch (e) {
      throw _mapAuthException(e);
    } catch (e) {
      throw ServerException('Không thể kết nối máy chủ Supabase: $e');
    }

    final user = res.user;
    if (user == null) {
      throw const AuthException('Không thể tạo tài khoản Supabase.');
    }
    if (user.identities != null && user.identities!.isEmpty) {
      throw const AuthException(
        'Email này đã được đăng ký trước đó. Hãy quay lại màn hình Đăng nhập.',
        'user_already_exists',
      );
    }

    final profile = UserProfileModel(
      id: user.id,
      fullName: fullName,
      username: normalizedEmail.split('@').first,
      email: normalizedEmail,
      studentId: studentId,
      className: className,
      major: major,
      university: university,
    );

    if (res.session == null) {
      try {
        await _client.auth.signInWithPassword(
          email: normalizedEmail,
          password: password,
        );
      } catch (_) {
        // Bỏ qua nếu dự án đang bật xác nhận email hoặc chưa kích hoạt session
      }
    }

    if (hasActiveSession) {
      try {
        await _client.from('profiles').upsert({
          'id': user.id,
          'full_name': fullName,
          'email': normalizedEmail,
          'student_id': studentId,
          'class_name': className,
          'major': major,
          'university': university,
        });
      } catch (_) {
        // Bỏ qua nếu trigger đã tự tạo hoặc chưa cấp quyền bảng profiles
      }
    }

    return profile;
  }

  @override
  Future<void> seedDemoDataIfNeeded() async {
    if (!hasActiveSession) return;
    try {
      await _client.rpc('seed_capgo_demo_for_current_user');
    } catch (_) {
      // Bỏ qua nếu SQL seed chưa được chạy hoặc không cần thiết
    }
  }

  @override
  Future<void> seedDemoDataIfNeeded() async {
    if (!hasActiveSession) return;
    try {
      await _client.rpc('seed_capgo_demo_for_current_user');
    } catch (_) {
      // Bỏ qua nếu SQL seed chưa được chạy hoặc không cần thiết
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    if (!EnvConfig.isSupabaseConfigured) return;
    await _client.auth.resetPasswordForEmail(email.trim().toLowerCase());
  }

  @override
  Future<void> logout() async {
    if (!EnvConfig.isSupabaseConfigured) return;
    await _client.auth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    if (!EnvConfig.isSupabaseConfigured) return;
    await _client.rpc('delete_my_account');
    await _client.auth.signOut();
  }
}
