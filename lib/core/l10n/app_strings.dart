import 'package:flutter/material.dart';

class AppStrings {
  final bool isEnglish;
  const AppStrings._(this.isEnglish);

  static AppStrings of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'vi';
    return AppStrings._(code == 'en');
  }

  static AppStrings fromLocale(Locale locale) =>
      AppStrings._(locale.languageCode == 'en');

  // Bottom Navigation & Offline Banner
  String get tabHome => 'Home';
  String get tabChat => 'Chat';
  String get tabUtilities => isEnglish ? 'Utilities' : 'Tiện ích';
  String get tabGames => isEnglish ? 'Games' : 'Giải trí';
  String get tabMenu => 'Menu';
  String get offlineBanner => isEnglish
      ? 'Offline Mode — Changes are saved in SQLite and synced automatically when online.'
      : 'Đang hoạt động Offline — Thay đổi được lưu vào SQLite & tự đồng bộ khi có mạng.';

  // Menu & Profile Hub
  String get menuTitle => isEnglish ? 'Menu & Account' : 'Menu';
  String get viewProfile => isEnglish ? 'Personal Profile (08.01)' : 'Trang cá nhân (08.01)';
  String get viewProfileSub => isEnglish
      ? 'Activity, Saved items, Photos & Student card'
      : 'Hoạt động, Nội dung đã lưu, Ảnh & Hồ sơ SV';
  String get editProfileTitle =>
      isEnglish ? 'Edit Profile & Student Info (08.02)' : 'Chỉnh sửa hồ sơ & Thông tin SV (08.02)';
  String get savedItemsTitle =>
      isEnglish ? 'Saved Library (08.04)' : 'Kho nội dung đã lưu (08.04)';
  String get savedItemsSub =>
      isEnglish ? 'Posts, Documents & Study links' : 'Bài viết, Tài liệu học tập & Liên kết';
  String get financeTitle =>
      isEnglish ? 'Student Finance & Receipt OCR (06.01)' : 'Tài chính sinh viên & OCR (06.01)';
  String get financeSub => isEnglish
      ? 'Expense tracking, Budgets, Group Funds, Bill Split'
      : 'Thu chi, Quét hóa đơn VND, Ngân sách, Quỹ nhóm';
  String get communityTitle =>
      isEnglish ? 'Community & Campus Life (04.01)' : 'Cộng đồng & Đời sống học đường (04.01)';
  String get communitySub => isEnglish
      ? 'Clubs, QR Events, VKU Map, Study Rooms'
      : 'CLB, Sự kiện QR, Bản đồ VKU, Phòng tự học';
  String get privacySecurityTitle =>
      isEnglish ? 'Privacy, Password & Blocked List (08.06)' : 'Quyền riêng tư, Mật khẩu & Chặn (08.06)';
  String get notificationsRemindersTitle =>
      isEnglish ? 'Notifications & Study Reminders (08.10)' : 'Thông báo & Lịch nhắc học tập (08.10)';
  String get appearanceLanguageTitle =>
      isEnglish ? 'Appearance, Font Size & Language (08.13)' : 'Giao diện, Cỡ chữ & Ngôn ngữ (08.13)';
  String get darkModeTitle =>
      isEnglish ? 'Dark Mode (Espresso Night)' : 'Giao diện tối (Dark Mode)';
  String get darkModeSub =>
      isEnglish ? 'Instant appearance toggle (08.13)' : 'Tuỳ chỉnh giao diện (08.13)';
  String get syncNowTitle =>
      isEnglish ? 'Sync Offline Queue Now' : 'Đồng bộ Offline ngay';
  String syncQueueSub(int count) => isEnglish
      ? 'LWW Queue: $count pending record(s)'
      : 'Hàng đợi LWW: $count bản ghi chờ đồng bộ';
  String get testingStatesTitle =>
      isEnglish ? 'QA Testing States & Validation (09.00)' : 'Bộ tình huống kiểm thử (09.00)';
  String get testingStatesSub =>
      isEnglish ? 'Error, Empty, Validation & Confirmations' : 'Trạng thái lỗi, trống, validation & xác nhận';
  String get logout => isEnglish ? 'Log Out' : 'Đăng xuất';
  String get deleteAccount =>
      isEnglish ? 'Delete Account & All Data' : 'Xóa tài khoản & toàn bộ dữ liệu';

  // Settings & Appearance
  String get settingsTitle =>
      isEnglish ? 'Settings & Preferences' : 'Cài đặt hệ thống';
  String get notificationsTab => isEnglish ? 'Notifications' : 'Thông báo';
  String get appearanceTab => isEnglish ? 'Appearance & Language' : 'Giao diện & Ngôn ngữ';
  String get themeModeLabel => isEnglish ? 'Color Theme' : 'Chế độ giao diện';
  String get themeLight => isEnglish ? 'Light' : 'Sáng';
  String get themeDark => isEnglish ? 'Dark' : 'Tối';
  String get themeSystem => isEnglish ? 'System' : 'Hệ thống';
  String get fontSizeLabel => isEnglish ? 'Font Size' : 'Cỡ chữ hiển thị';
  String get fontSmall => isEnglish ? 'Small' : 'Nhỏ';
  String get fontMedium => isEnglish ? 'Medium' : 'Vừa';
  String get fontLarge => isEnglish ? 'Large' : 'Lớn';
  String get reduceMotionLabel => isEnglish ? 'Reduce Motion' : 'Giảm hiệu ứng chuyển động';
  String get languageLabel => isEnglish ? 'App Language' : 'Ngôn ngữ ứng dụng';
  String get langVi => 'Tiếng Việt';
  String get langEn => 'English';
  String get langSystem => isEnglish ? 'Device' : 'Theo thiết bị';
  String get previewTitle => isEnglish ? 'Live Preview' : 'Xem trước giao diện';
  String get previewBody => isEnglish
      ? 'Paper & Coffee interface adapts immediately when you switch theme, font size, or language.'
      : 'Giao diện Paper & Coffee tự động cập nhật tức thì khi bạn đổi chế độ sáng/tối, cỡ chữ hoặc ngôn ngữ.';

  // Profile & Security
  String get profileTitle => isEnglish ? 'Personal Profile' : 'Hồ sơ cá nhân';
  String get editProfile => isEnglish ? 'Edit Profile' : 'Chỉnh sửa hồ sơ';
  String get privacySecurityScreenTitle =>
      isEnglish ? 'Privacy & Security' : 'Quyền riêng tư & Bảo mật';
  String get cancel => isEnglish ? 'Cancel' : 'Hủy';
  String get save => isEnglish ? 'Save Changes' : 'Lưu thay đổi';
}
