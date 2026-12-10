import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;

import '../../../../core/constants/env_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/user_profile_model.dart';

abstract class AuthRemoteDataSource {
  bool get hasActiveSession;
  Future<UserProfileModel> login(String email, String password);
  Future<UserProfileModel> register({
    required String fullName,
    required String studentId,
    required String className,
    required String university,
    required String email,
    required String password,
  });
  Future<void> seedDemoDataIfNeeded();
  Future<void> resetPassword(String email);
  Future<void> logout();
  Future<void> deleteAccount();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  SupabaseClient get _client => Supabase.instance.client;

  @override
  bool get hasActiveSession =>
      EnvConfig.isSupabaseConfigured && _client.auth.currentSession != null;

  @override
  Future<UserProfileModel> login(String email, String password) async {
    if (!EnvConfig.isSupabaseConfigured) {
      throw const ServerException('Chưa cấu hình Supabase URL/Key.');
    }
    try {
      final res = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        throw const AuthException('Email hoặc mật khẩu chưa đúng.');
      }
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();
      if (row != null) return UserProfileModel.fromJson(row);
      return UserProfileModel(
        id: user.id,
        fullName: (user.userMetadata?['full_name'] as String?) ?? 'Nguyễn An',
        username: email.split('@').first,
        email: email,
        studentId: (user.userMetadata?['student_id'] as String?) ?? 'SV240001',
        className: (user.userMetadata?['class_name'] as String?) ?? 'CNTT 24A',
        university: (user.userMetadata?['university'] as String?) ??
            'Đại học CNTT & TT Việt - Hàn (VKU)',
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Email hoặc mật khẩu chưa đúng: $e');
    }
  }

  @override
  Future<UserProfileModel> register({
    required String fullName,
    required String studentId,
    required String className,
    required String university,
    required String email,
    required String password,
  }) async {
    if (!EnvConfig.isSupabaseConfigured) {
      throw const ServerException('Chưa cấu hình Supabase URL/Key.');
    }
    try {
      final res = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'student_id': studentId,
          'class_name': className,
          'university': university,
        },
      );
      final user = res.user;
      if (user == null) {
        throw const AuthException('Không thể tạo tài khoản Supabase.');
      }
      return UserProfileModel(
        id: user.id,
        fullName: fullName,
        username: email.split('@').first,
        email: email,
        studentId: studentId,
        className: className,
        university: university,
      );
    } catch (e) {
      throw AuthException('Đăng ký thất bại: $e');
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
    await _client.auth.resetPasswordForEmail(email);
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
