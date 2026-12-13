import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String studentId;
  final String className;
  final String major;
  final String university;
  final String bio;
  final String? avatarUrl;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.studentId,
    required this.className,
    this.major = 'Công nghệ thông tin',
    required this.university,
    this.bio = 'Học cùng nhau, tiến bộ mỗi ngày.',
    this.avatarUrl,
  });

  @override
  List<Object?> get props => [
        id,
        fullName,
        username,
        email,
        studentId,
        className,
        major,
        university,
        bio,
        avatarUrl,
      ];
}
