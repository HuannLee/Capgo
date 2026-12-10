import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/user_profile.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserProfile?>> getCurrentUser();

  Future<Either<Failure, UserProfile>> login({
    required String email,
    required String password,
    bool rememberMe = true,
  });

  Future<Either<Failure, UserProfile>> register({
    required String fullName,
    required String studentId,
    required String className,
    required String university,
    required String email,
    required String password,
  });

  Future<Either<Failure, Unit>> resetPassword({
    required String identifier,
    required String newPassword,
  });

  Future<Either<Failure, Unit>> logout();

  Future<Either<Failure, Unit>> deleteAccount();
}
