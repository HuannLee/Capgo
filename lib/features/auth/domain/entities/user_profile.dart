import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String studentId;
  final String className;
  final String university;
  final String bio;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.studentId,
    required this.className,
    required this.university,
    this.bio = 'Học cùng nhau, tiến bộ mỗi ngày.',
  });

  @override
  List<Object?> get props => [
        id,
        fullName,
        username,
        email,
        studentId,
        className,
        university,
        bio,
      ];
}
