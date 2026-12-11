import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/avatar_cache_controller.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../auth/domain/entities/user_profile.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/profile_entities.dart';
import '../../domain/usecases/profile_usecases.dart';

class ProfileState {
  final bool isLoading;
  final ProfileBundle? bundle;
  final String? errorMessage;

  const ProfileState({
    this.isLoading = false,
    this.bundle,
    this.errorMessage,
  });

  ProfileState copyWith({
    bool? isLoading,
    ProfileBundle? bundle,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      bundle: bundle ?? this.bundle,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ProfileController extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    final userId = ref.watch(authControllerProvider.select((s) => s.user?.id));
    if (userId == null || !sl.isRegistered<GetProfileBundleUseCase>()) {
      return const ProfileState();
    }
    Future.microtask(() => loadBundle());
    return const ProfileState(isLoading: true);
  }

  Future<void> loadBundle() async {
    final user = ref.read(authControllerProvider).user;
    if (user == null || !sl.isRegistered<GetProfileBundleUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    final res = await sl<GetProfileBundleUseCase>()(
      userId: user.id,
      userEmail: user.email,
      fallbackFullName: user.fullName,
      fallbackUsername: user.username,
      fallbackStudentId: user.studentId,
      fallbackClassName: user.className,
      fallbackMajor: user.major,
      fallbackUniversity: user.university,
      fallbackBio: user.bio,
    );
    res.fold(
      (f) => state = state.copyWith(isLoading: false, errorMessage: f.message),
      (bundle) {
        state = state.copyWith(
          isLoading: false,
          bundle: bundle,
          clearError: true,
        );
        ref
            .read(avatarCacheProvider.notifier)
            .put(bundle.profile.id, bundle.profile.avatarUrl);
        _syncAuthUserFromExtended(bundle.profile);
        ref.read(themeControllerProvider.notifier).applyStoragePreferences(
              themeMode: bundle.profile.themeMode,
              fontScaleKey: bundle.profile.fontScale,
              reduceMotion: bundle.profile.reduceMotion,
              language: bundle.profile.language,
            );
      },
    );
  }

  void _syncAuthUserFromExtended(ExtendedUserProfile ext) {
    final current = ref.read(authControllerProvider).user;
    if (current == null) return;
    final nextUser = UserProfile(
      id: ext.id,
      fullName: ext.fullName,
      username: ext.username,
      email: ext.email,
      studentId: ext.studentId,
      className: ext.className,
      major: ext.major,
      university: ext.university,
      bio: ext.bio,
      avatarUrl: ext.avatarUrl ?? current.avatarUrl,
    );
    if (nextUser == current) return;
    ref.read(authControllerProvider.notifier).updateCachedUser(nextUser);
  }

  Future<String?> updateProfile({
    required String fullName,
    required String username,
    required String bio,
  }) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<UpdateProfileUseCase>()(
      userId: user.id,
      fullName: fullName,
      username: username,
      bio: bio,
    );
    return res.fold(
      (f) => f.message,
      (updated) async {
        _syncAuthUserFromExtended(updated);
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> updateStudentInfo({
    required String university,
    required String major,
    required String className,
    required String cohort,
    required String studentId,
  }) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<UpdateStudentInfoUseCase>()(
      userId: user.id,
      university: university,
      major: major,
      className: className,
      cohort: cohort,
      studentId: studentId,
    );
    return res.fold(
      (f) => f.message,
      (updated) async {
        _syncAuthUserFromExtended(updated);
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> updateAvatar(String? avatarUrl) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<UpdateProfileUseCase>().updateAvatar(
      userId: user.id,
      avatarUrl: avatarUrl,
    );
    return res.fold(
      (f) => f.message,
      (updated) async {
        ref
            .read(avatarCacheProvider.notifier)
            .put(updated.id, updated.avatarUrl);
        final current = ref.read(authControllerProvider).user;
        if (current != null) {
          ref.read(authControllerProvider.notifier).updateCachedUser(
                UserProfile(
                  id: updated.id,
                  fullName: updated.fullName,
                  username: updated.username,
                  email: updated.email,
                  studentId: updated.studentId,
                  className: updated.className,
                  major: updated.major,
                  university: updated.university,
                  bio: updated.bio,
                  avatarUrl: updated.avatarUrl,
                ),
              );
        }
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> updatePrivacy(PrivacySettings settings) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<UpdateSettingsUseCase>().updatePrivacy(
      userId: user.id,
      settings: settings,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> updateNotifications(NotificationSettings settings) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<UpdateSettingsUseCase>().updateNotifications(
      userId: user.id,
      settings: settings,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> updateAppearance({
    required String themeMode,
    required String fontScale,
    required bool reduceMotion,
    required String language,
  }) async {
    // Áp dụng ngay lập tức trên UI toàn app
    ref.read(themeControllerProvider.notifier).applyStoragePreferences(
          themeMode: themeMode,
          fontScaleKey: fontScale,
          reduceMotion: reduceMotion,
          language: language,
        );

    final user = ref.read(authControllerProvider).user;
    if (user == null || !sl.isRegistered<UpdateSettingsUseCase>()) {
      return null;
    }
    final res = await sl<UpdateSettingsUseCase>().updateAppearance(
      userId: user.id,
      themeMode: themeMode,
      fontScale: fontScale,
      reduceMotion: reduceMotion,
      language: language,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ChangePasswordUseCase>()(
      userId: user.id,
      email: user.email,
      currentPassword: currentPassword,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
    return res.fold((f) => f.message, (_) => null);
  }

  Future<String?> addSavedItem({
    required String itemType,
    required String title,
    String subtitle = '',
    String? url,
  }) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageSavedItemsUseCase>().add(
      userId: user.id,
      itemType: itemType,
      title: title,
      subtitle: subtitle,
      url: url,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> removeSavedItem(String itemId) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageSavedItemsUseCase>().remove(
      userId: user.id,
      itemId: itemId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> blockUser({
    required String blockedName,
    String blockedUsername = '',
  }) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageBlockedUsersUseCase>().block(
      userId: user.id,
      blockedName: blockedName,
      blockedUsername: blockedUsername,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadBundle();
        return null;
      },
    );
  }

  Future<String?> unblockUser(String blockId) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageBlockedUsersUseCase>().unblock(
      userId: user.id,
      blockId: blockId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadBundle();
        return null;
      },
    );
  }
}

final profileControllerProvider =
    NotifierProvider<ProfileController, ProfileState>(ProfileController.new);
