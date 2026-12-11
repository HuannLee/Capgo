import '../../domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.id,
    required super.fullName,
    required super.username,
    required super.email,
    required super.studentId,
    required super.className,
    super.major,
    required super.university,
    super.bio,
    super.avatarUrl,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final email = (json['email'] as String?) ?? 'demo@vku.udn.vn';
    return UserProfileModel(
      id: (json['id'] as String?) ?? 'demo-user-001',
      fullName: (json['full_name'] as String?) ?? 'Nguyễn An',
      username: (json['username'] as String?) ?? email.split('@').first,
      email: email,
      studentId: (json['student_id'] as String?) ?? 'SV240001',
      className: (json['class_name'] as String?) ?? 'CNTT 24A',
      major: (json['major'] as String?) ?? 'Công nghệ thông tin',
      university: (json['university'] as String?) ??
          'Đại học CNTT & TT Việt - Hàn (VKU)',
      bio: (json['bio'] as String?) ?? 'Học cùng nhau, tiến bộ mỗi ngày.',
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson({String? passwordHash}) {
    return {
      'id': id,
      'full_name': fullName,
      'username': username,
      'email': email,
      'password_hash': ?passwordHash,
      'student_id': studentId,
      'class_name': className,
      'major': major,
      'university': university,
      'bio': bio,
      'avatar_url': ?avatarUrl,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}
