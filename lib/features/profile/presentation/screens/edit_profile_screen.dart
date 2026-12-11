import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/vku_constants.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/profile_controller.dart';

/// Màn hình 08.02, 08.03, 08.05 - Chỉnh sửa hồ sơ, ảnh đại diện & thông tin sinh viên.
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
        imageQuality: 85,
        maxWidth: 800,
      );
      if (file == null) return;
      final err = await ref
          .read(profileControllerProvider.notifier)
          .updateAvatar(file.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'Đã cập nhật ảnh đại diện!')),
      );
    } catch (e) {
      if (!mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final avatarUrl = ref.watch(profileControllerProvider).bundle?.profile.avatarUrl;
    final initial = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()[0].toUpperCase()
        : 'C';

    return Scaffold(
      appBar: AppBar(title: const Text('Chỉnh sửa hồ sơ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            child: Column(
              children: [
                if (avatarUrl != null && avatarUrl.isNotEmpty && !kIsWeb)
                  CircleAvatar(
                    radius: 38,
                    backgroundImage: avatarUrl.startsWith('http')
                        ? NetworkImage(avatarUrl) as ImageProvider
                        : FileImage(File(avatarUrl)),
                  )
                else
                  CircleAvatar(
                    radius: 38,
                    backgroundColor:
                        isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: isDark ? AppColors.darkPrimary : AppColors.primary,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _pickAvatar(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 16),
                      label: const Text('Chụp ảnh'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _pickAvatar(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: const Text('Thư viện'),
                    ),
                    if (avatarUrl != null)
                      TextButton(
                        onPressed: () => ref
                            .read(profileControllerProvider.notifier)
                            .updateAvatar(null),
                        child: const Text(
                          'Xóa ảnh',
                          style: TextStyle(color: AppColors.danger),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Thông tin cá nhân (08.02)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Họ và tên *'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _usernameCtrl,
            decoration: const InputDecoration(
              labelText: 'Tên người dùng (username) *',
              prefixText: '@',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _bioCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Giới thiệu bản thân'),
          ),
          const SizedBox(height: 18),
          const Text(
            'Thông tin sinh viên VKU (08.05)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          PaperCard(
            backgroundColor:
                isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
            child: const Row(
              children: [
                Icon(Icons.school_outlined, color: AppColors.primary, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    VkuConstants.universityName,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: VkuConstants.majors.contains(_selectedMajor)
                ? _selectedMajor
                : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Ngành học tại VKU *'),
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _classCtrl,
                  decoration: const InputDecoration(labelText: 'Lớp sinh hoạt *'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _cohortCtrl,
                  decoration: const InputDecoration(labelText: 'Khóa học'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _studentIdCtrl,
            decoration: const InputDecoration(labelText: 'Mã sinh viên *'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _saving ? null : _saveAll,
            child: Text(_saving ? 'Đang lưu...' : 'Lưu thay đổi'),
          ),
        ],
      ),
    );
  }
}
