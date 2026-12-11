import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/vku_constants.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../../core/widgets/user_avatar.dart';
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

  @override
  Widget build(BuildContext context) {
    final avatarUrl =
        ref.watch(profileControllerProvider).bundle?.profile.avatarUrl ??
            ref.watch(authControllerProvider).user?.avatarUrl;
    final displayName = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : (ref.watch(authControllerProvider).user?.fullName ?? 'C');

    return Scaffold(
      appBar: AppBar(title: const Text('Chỉnh sửa hồ sơ')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            child: Column(
              children: [
                UserAvatar(
                  avatarUrl: avatarUrl,
                  fallbackName: displayName,
                  radius: 38,
                ),
                if (_uploadingAvatar) ...[
                  const SizedBox(height: 8),
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _uploadingAvatar
                          ? null
                          : () => _pickAvatar(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 16),
                      label: const Text('Chụp ảnh'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _uploadingAvatar
                          ? null
                          : () => _pickAvatar(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: const Text('Thư viện'),
                    ),
                    if (avatarUrl != null && avatarUrl.isNotEmpty)
                      TextButton(
                        onPressed: _uploadingAvatar
                            ? null
                            : () => ref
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
            'Thông tin cá nhân',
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
            'Thông tin sinh viên',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
