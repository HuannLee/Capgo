import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/vku_constants.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/profile_controller.dart';

/// Chỉnh sửa hồ sơ, ảnh đại diện & thông tin sinh viên.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _classCtrl = TextEditingController();
  final _cohortCtrl = TextEditingController();
  final _studentIdCtrl = TextEditingController();
  final _picker = ImagePicker();

  String _selectedMajor = VkuConstants.majors.first;
  bool _hydrated = false;
  bool _saving = false;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _hydrate());
  }

  void _hydrate() {
    if (_hydrated) return;
    final bundle = ref.read(profileControllerProvider).bundle;
    final authUser = ref.read(authControllerProvider).user;
    final p = bundle?.profile;
    if (p == null && authUser == null) return;
    _hydrated = true;
    setState(() {
      _nameCtrl.text = p?.fullName ?? authUser?.fullName ?? '';
      _usernameCtrl.text = p?.username ?? authUser?.username ?? '';
      _bioCtrl.text = p?.bio ?? authUser?.bio ?? '';
      _selectedMajor = p?.major ?? authUser?.major ?? VkuConstants.majors.first;
      _classCtrl.text = p?.className ?? authUser?.className ?? '';
      _cohortCtrl.text = p?.cohort ?? '2024 – 2028';
      _studentIdCtrl.text = p?.studentId ?? authUser?.studentId ?? '';
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    _classCtrl.dispose();
    _cohortCtrl.dispose();
    _studentIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 320,
        maxHeight: 320,
      );
      if (file == null) return;
      if (mounted) setState(() => _uploadingAvatar = true);
      final err = await ref
          .read(profileControllerProvider.notifier)
          .updateAvatar(file.path);
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'Đã cập nhật ảnh đại diện!')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingAvatar = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể chọn ảnh: $e')),
      );
    }
  }

  Future<void> _saveAll() async {
    setState(() => _saving = true);
    final ctrl = ref.read(profileControllerProvider.notifier);

    final errProfile = await ctrl.updateProfile(
      fullName: _nameCtrl.text.trim(),
      username: _usernameCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
    );
    if (errProfile != null) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errProfile)),
        );
      }
      return;
    }

    final errStudent = await ctrl.updateStudentInfo(
      university: VkuConstants.universityName,
      major: _selectedMajor,
      className: _classCtrl.text.trim(),
      cohort: _cohortCtrl.text.trim(),
      studentId: _studentIdCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (errStudent != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errStudent)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã lưu hồ sơ & thông tin sinh viên!')),
    );
    context.pop();
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
    String? prefixText,
  }) {
    return InputDecoration(
      labelText: labelText,
      prefixText: prefixText,
      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final avatarUrl =
        ref.watch(profileControllerProvider).bundle?.profile.avatarUrl ??
            ref.watch(authControllerProvider).user?.avatarUrl;
    final displayName = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : (ref.watch(authControllerProvider).user?.fullName ?? 'C');

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Chỉnh sửa hồ sơ',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Avatar Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor, width: 1.5),
                      ),
                      child: UserAvatar(
                        avatarUrl: avatarUrl,
                        fallbackName: displayName,
                        radius: 40,
                      ),
                    ),
                    if (_uploadingAvatar)
                      Container(
                        width: 86,
                        height: 86,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _uploadingAvatar
                          ? null
                          : () => _pickAvatar(ImageSource.camera),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textPrimary,
                        side: BorderSide(color: borderColor),
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.camera_alt_outlined, size: 16),
                      label: const Text(
                        'Chụp ảnh',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _uploadingAvatar
                          ? null
                          : () => _pickAvatar(ImageSource.gallery),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textPrimary,
                        side: BorderSide(color: borderColor),
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: const Text(
                        'Thư viện',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (avatarUrl != null && avatarUrl.isNotEmpty)
                      TextButton(
                        onPressed: _uploadingAvatar
                            ? null
                            : () => ref
                                .read(profileControllerProvider.notifier)
                                .updateAvatar(null),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text(
                          'Xóa ảnh',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Personal Info Section
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Thông tin cá nhân',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _nameCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Họ và tên *',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _usernameCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Tên người dùng (username) *',
                    prefixText: '@',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bioCtrl,
                  maxLines: 3,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Giới thiệu bản thân',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Student Info Section
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Thông tin sinh viên',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: VkuConstants.majors.contains(_selectedMajor)
                      ? _selectedMajor
                      : null,
                  isExpanded: true,
                  dropdownColor: surface,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Ngành học tại VKU *',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                  items: VkuConstants.majors
                      .map(
                        (m) => DropdownMenuItem<String>(
                          value: m,
                          child: Text(m, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedMajor = v);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _classCtrl,
                        style: TextStyle(fontSize: 14, color: textPrimary),
                        decoration: _fieldDecoration(
                          labelText: 'Lớp sinh hoạt *',
                          fillColor: softFill,
                          borderColor: borderColor,
                          primary: primary,
                          secondaryText: secondaryText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _cohortCtrl,
                        style: TextStyle(fontSize: 14, color: textPrimary),
                        decoration: _fieldDecoration(
                          labelText: 'Khóa học',
                          fillColor: softFill,
                          borderColor: borderColor,
                          primary: primary,
                          secondaryText: secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _studentIdCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Mã sinh viên *',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _saving ? null : _saveAll,
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: primaryOnFill,
                minimumSize: const Size(double.infinity, 48),
                shape: const StadiumBorder(),
              ),
              child: Text(
                _saving ? 'Đang lưu...' : 'Lưu thay đổi',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}