import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/vku_constants.dart';
import '../../../../core/di/injection_container.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/auth_usecases.dart';

class AuthState {
  final bool isLoading;
  final UserProfile? user;
  final String? errorMessage;

  const AuthState({
    this.isLoading = false,
    this.user,
    this.errorMessage,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    bool? isLoading,
    UserProfile? user,
    bool clearUser = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(restoreSession);
    return const AuthState();
  }

  Future<void> restoreSession() async {
    if (!sl.isRegistered<GetCurrentUserUseCase>()) return;
    final result = await sl<GetCurrentUserUseCase>()();
    result.fold(
      (_) {},
      (user) {
        if (user != null) {
          state = state.copyWith(user: user, clearError: true);
        }
      },
    );
  }

  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await sl<LoginUseCase>()(
      email: email,
      password: password,
      rememberMe: rememberMe,
    );
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (user) {
        state = state.copyWith(isLoading: false, user: user, clearError: true);
        return true;
      },
    );
  }

  Future<bool> register({
    required String fullName,
    required String studentId,
    required String className,
    required String major,
    String university = VkuConstants.universityName,
    required String email,
    required String password,
    required bool acceptedTerms,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await sl<RegisterUseCase>()(
      fullName: fullName,
      studentId: studentId,
      className: className,
      major: major,
      university: university,
      email: email,
      password: password,
      acceptedTerms: acceptedTerms,
    );
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (user) {
        state = state.copyWith(isLoading: false, user: user, clearError: true);
        return true;
      },
    );
  }

  Future<bool> resetPassword({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await sl<ResetPasswordUseCase>()(
      identifier: identifier,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (_) {
        state = state.copyWith(isLoading: false, clearError: true);
        return true;
      },
    );
  }

  Future<void> logout() async {
    await sl<LogoutUseCase>()();
    state = const AuthState();
  }

  void updateCachedUser(UserProfile updated) {
    state = state.copyWith(user: updated, clearError: true);
  }

  Future<bool> deleteAccount() async {
    state = state.copyWith(isLoading: true, clearError: true);
    final result = await sl<DeleteAccountUseCase>()();
    return result.fold(
      (failure) {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (_) {
        state = const AuthState();
        return true;
      },
    );
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);
