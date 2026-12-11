import 'package:equatable/equatable.dart';

class PrivacySettings extends Equatable {
  final String profileVisibility; // 'everyone' | 'friends' | 'only_me'
  final bool showSchoolMajor;
  final bool showEmail;
  final bool showOnline;
  final bool filterStrangerMessages;

  const PrivacySettings({
    this.profileVisibility = 'everyone',
    this.showSchoolMajor = true,
    this.showEmail = false,
    this.showOnline = true,
    this.filterStrangerMessages = true,
  });

  Map<String, dynamic> toJson() => {
        'profile_visibility': profileVisibility,
        'show_school_major': showSchoolMajor,
        'show_email': showEmail,
        'show_online': showOnline,
        'filter_stranger_messages': filterStrangerMessages,
      };

  factory PrivacySettings.fromJson(Map<String, dynamic> json) {
    return PrivacySettings(
      profileVisibility:
          (json['profile_visibility'] as String?) ?? 'everyone',
      showSchoolMajor: json['show_school_major'] as bool? ?? true,
      showEmail: json['show_email'] as bool? ?? false,
      showOnline: json['show_online'] as bool? ?? true,
      filterStrangerMessages:
          json['filter_stranger_messages'] as bool? ?? true,
    );
  }

  PrivacySettings copyWith({
    String? profileVisibility,
    bool? showSchoolMajor,
    bool? showEmail,
    bool? showOnline,
    bool? filterStrangerMessages,
  }) {
    return PrivacySettings(
      profileVisibility: profileVisibility ?? this.profileVisibility,
      showSchoolMajor: showSchoolMajor ?? this.showSchoolMajor,
      showEmail: showEmail ?? this.showEmail,
      showOnline: showOnline ?? this.showOnline,
      filterStrangerMessages:
          filterStrangerMessages ?? this.filterStrangerMessages,
    );
  }

  @override
  List<Object?> get props => [
        profileVisibility,
        showSchoolMajor,
        showEmail,
        showOnline,
        filterStrangerMessages,
      ];
}

class NotificationSettings extends Equatable {
  final bool pushEnabled;
  final bool messages;
  final bool friendRequests;
  final bool comments;
  final bool studyReminders;
  final bool sound;
  final int classRemindMinutes; // 5 | 15 | 30
  final int deadlineRemindDays; // 1 | 2 | 3
  final bool dailyRepeat;

  const NotificationSettings({
    this.pushEnabled = true,
    this.messages = true,
    this.friendRequests = true,
    this.comments = true,
    this.studyReminders = true,
    this.sound = true,
    this.classRemindMinutes = 15,
    this.deadlineRemindDays = 1,
    this.dailyRepeat = true,
  });

  Map<String, dynamic> toJson() => {
        'push_enabled': pushEnabled,
        'messages': messages,
        'friend_requests': friendRequests,
        'comments': comments,
        'study_reminders': studyReminders,
        'sound': sound,
        'class_remind_minutes': classRemindMinutes,
        'deadline_remind_days': deadlineRemindDays,
        'daily_repeat': dailyRepeat,
      };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      pushEnabled: json['push_enabled'] as bool? ?? true,
      messages: json['messages'] as bool? ?? true,
      friendRequests: json['friend_requests'] as bool? ?? true,
      comments: json['comments'] as bool? ?? true,
      studyReminders: json['study_reminders'] as bool? ?? true,
      sound: json['sound'] as bool? ?? true,
      classRemindMinutes:
          (json['class_remind_minutes'] as num? ?? 15).toInt(),
      deadlineRemindDays:
          (json['deadline_remind_days'] as num? ?? 1).toInt(),
      dailyRepeat: json['daily_repeat'] as bool? ?? true,
    );
  }

  NotificationSettings copyWith({
    bool? pushEnabled,
    bool? messages,
    bool? friendRequests,
    bool? comments,
    bool? studyReminders,
    bool? sound,
    int? classRemindMinutes,
    int? deadlineRemindDays,
    bool? dailyRepeat,
  }) {
    return NotificationSettings(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      messages: messages ?? this.messages,
      friendRequests: friendRequests ?? this.friendRequests,
      comments: comments ?? this.comments,
      studyReminders: studyReminders ?? this.studyReminders,
      sound: sound ?? this.sound,
      classRemindMinutes: classRemindMinutes ?? this.classRemindMinutes,
      deadlineRemindDays: deadlineRemindDays ?? this.deadlineRemindDays,
      dailyRepeat: dailyRepeat ?? this.dailyRepeat,
    );
  }

  @override
  List<Object?> get props => [
        pushEnabled,
        messages,
        friendRequests,
        comments,
        studyReminders,
        sound,
        classRemindMinutes,
        deadlineRemindDays,
        dailyRepeat,
      ];
}

class ExtendedUserProfile extends Equatable {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String studentId;
  final String className;
  final String major;
  final String cohort;
  final String university;
  final String bio;
  final String? avatarUrl;
  final String themeMode; // 'light' | 'dark' | 'system'
  final String fontScale; // 'small' | 'medium' | 'large'
  final bool reduceMotion;
  final String language; // 'vi' | 'en' | 'system'
  final PrivacySettings privacySettings;
  final NotificationSettings notificationSettings;

  const ExtendedUserProfile({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.studentId,
    required this.className,
    this.major = 'Công nghệ thông tin',
    this.cohort = '2024 – 2028',
    required this.university,
    this.bio = 'Học cùng nhau, tiến bộ mỗi ngày.',
    this.avatarUrl,
    this.themeMode = 'light',
    this.fontScale = 'medium',
    this.reduceMotion = false,
    this.language = 'vi',
    this.privacySettings = const PrivacySettings(),
    this.notificationSettings = const NotificationSettings(),
  });

  ExtendedUserProfile copyWith({
    String? fullName,
    String? username,
    String? studentId,
    String? className,
    String? major,
    String? cohort,
    String? university,
    String? bio,
    String? avatarUrl,
    bool clearAvatar = false,
    String? themeMode,
    String? fontScale,
    bool? reduceMotion,
    String? language,
    PrivacySettings? privacySettings,
    NotificationSettings? notificationSettings,
  }) {
    return ExtendedUserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      email: email,
      studentId: studentId ?? this.studentId,
      className: className ?? this.className,
      major: major ?? this.major,
      cohort: cohort ?? this.cohort,
      university: university ?? this.university,
      bio: bio ?? this.bio,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      themeMode: themeMode ?? this.themeMode,
      fontScale: fontScale ?? this.fontScale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      language: language ?? this.language,
      privacySettings: privacySettings ?? this.privacySettings,
      notificationSettings: notificationSettings ?? this.notificationSettings,
    );
  }

  @override
  List<Object?> get props => [
        id,
        fullName,
        username,
        email,
        studentId,
        className,
        major,
        cohort,
        university,
        bio,
        avatarUrl,
        themeMode,
        fontScale,
        reduceMotion,
        language,
        privacySettings,
        notificationSettings,
      ];
}

class BlockedUserItem extends Equatable {
  final String id;
  final String userId;
  final String blockedUserId;
  final String blockedName;
  final String blockedUsername;
  final DateTime createdAt;

  const BlockedUserItem({
    required this.id,
    required this.userId,
    required this.blockedUserId,
    required this.blockedName,
    this.blockedUsername = '',
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        blockedUserId,
        blockedName,
        blockedUsername,
        createdAt,
      ];
}

class SavedItem extends Equatable {
  final String id;
  final String userId;
  final String itemType; // 'post' | 'document' | 'link'
  final String? referenceId;
  final String title;
  final String subtitle;
  final String? url;
  final DateTime createdAt;

  const SavedItem({
    required this.id,
    required this.userId,
    required this.itemType,
    this.referenceId,
    required this.title,
    this.subtitle = '',
    this.url,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        itemType,
        referenceId,
        title,
        subtitle,
        url,
        createdAt,
      ];
}

class ProfileStats extends Equatable {
  final int postsCount;
  final int friendsCount;
  final int groupsCount;

  const ProfileStats({
    this.postsCount = 0,
    this.friendsCount = 0,
    this.groupsCount = 0,
  });

  @override
  List<Object?> get props => [postsCount, friendsCount, groupsCount];
}

class ProfilePostPreview extends Equatable {
  final String id;
  final String content;
  final String topic;
  final List<String> imageUrls;
  final int likesCount;
  final int commentsCount;
  final DateTime createdAt;

  const ProfilePostPreview({
    required this.id,
    required this.content,
    required this.topic,
    this.imageUrls = const [],
    this.likesCount = 0,
    this.commentsCount = 0,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        content,
        topic,
        imageUrls,
        likesCount,
        commentsCount,
        createdAt,
      ];
}

class PasswordStrengthReport extends Equatable {
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasDigit;
  final bool hasSpecialChar;

  const PasswordStrengthReport({
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasDigit,
    required this.hasSpecialChar,
  });

  int get metCount =>
      (hasMinLength ? 1 : 0) +
      (hasUppercase ? 1 : 0) +
      (hasDigit ? 1 : 0) +
      (hasSpecialChar ? 1 : 0);

  bool get isStrong => metCount == 4;

  @override
  List<Object?> get props => [
        hasMinLength,
        hasUppercase,
        hasDigit,
        hasSpecialChar,
      ];
}

class ProfileBundle extends Equatable {
  final ExtendedUserProfile profile;
  final ProfileStats stats;
  final List<ProfilePostPreview> recentPosts;
  final List<String> galleryImages;
  final List<SavedItem> savedItems;
  final List<BlockedUserItem> blockedUsers;

  const ProfileBundle({
    required this.profile,
    this.stats = const ProfileStats(),
    this.recentPosts = const [],
    this.galleryImages = const [],
    this.savedItems = const [],
    this.blockedUsers = const [],
  });

  @override
  List<Object?> get props => [
        profile,
        stats,
        recentPosts,
        galleryImages,
        savedItems,
        blockedUsers,
      ];
}
