import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/feed_controller.dart';

/// Màn hình 02.02 (Tạo bài viết mới), 02.02a (Đăng bài hoàn tất) & 09.02 (Bài viết còn trống).
class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _contentController = TextEditingController();
  final List<String> _hashtags = [];
  final List<String> _imagePaths = [];
  String _selectedTopic = 'Chia sẻ học tập';
  String _selectedVisibility = 'public';
  bool _isSubmitting = false;

  static const _topics = [
    'Chia sẻ học tập',
    'Tài liệu môn học',
    'Nhóm UI/UX',
    'Hỏi đáp bài tập',
  ];

  static const _visibilities = [
    ('public', 'Công khai (Toàn trường VKU)'),
    ('class', 'Bạn bè cùng lớp'),
    ('friends', 'Bạn bè'),
    ('group', 'Nhóm'),
  ];

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _imagePaths.add(picked.path));
    }
  }

  void _toggleHashtag(String tag) {
    setState(() {
      if (_hashtags.contains(tag)) {
        _hashtags.remove(tag);
      } else {
        _hashtags.add(tag);
      }
    });
  }

  Future<void> _submit() async {
    if (_contentController.text.trim().isEmpty && _imagePaths.isEmpty) {
      _showEmptyValidationDialog();
      return;
    }

    setState(() => _isSubmitting = true);
    final user = ref.read(authControllerProvider).user;
    final err = await ref.read(feedControllerProvider.notifier).createPost(
          authorId: user?.id ?? '',
          authorName: user?.fullName ?? 'Nguyễn An',
          content: _contentController.text,
          topic: _selectedTopic,
          hashtags: _hashtags,
          imagePaths: _imagePaths,
          visibility: _selectedVisibility,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (err != null) {
      _showEmptyValidationDialog(customMessage: err);
    } else {
      _showSuccessDialog();
    }
  }

  /// Dialog 09.02 - Bài viết thiếu nội dung
  void _showEmptyValidationDialog({String? customMessage}) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMain,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: AppColors.danger),
            SizedBox(width: 8),
            Text(
              'Bài viết còn trống',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: Text(
          customMessage ??
              'Thêm nội dung hoặc hình ảnh trước khi đăng bài viết. Bản nháp của bạn vẫn được giữ.',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(
              'Tiếp tục soạn bài',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dialog 02.02a - Đăng bài hoàn tất
  void _showSuccessDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgMain,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.success),
            SizedBox(width: 8),
            Text(
              'Bài viết đã sẵn sàng',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: const Text(
          'Nội dung và ảnh đính kèm đã được lưu. Bạn có thể tiếp tục khám phá bảng tin.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              context.pop();
            },
            child: const Text('Về bảng tin'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bài viết'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              key: const Key('create_post_submit'),
              onPressed: _isSubmitting ? null : _submit,
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Đăng bài',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              LiveUserAvatar(
                userId: user?.id,
                avatarUrl: user?.avatarUrl,
                fallbackName: user?.fullName ?? 'Nguyễn An',
                radius: 20,
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.fullName ?? 'Nguyễn An',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'Bạn bè · ${user?.className ?? 'Lớp CNTT'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('create_post_content'),
            controller: _contentController,
            maxLines: 6,
            decoration: const InputDecoration(
              hintText: 'Nhập nội dung bài viết...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: ['HocCungNhau', 'CapGo', 'UIUX'].map((tag) {
              final selected = _hashtags.contains(tag);
              return FilterChip(
                label: Text('#$tag'),
                selected: selected,
                selectedColor: AppColors.bgWarm,
                checkmarkColor: AppColors.primary,
                onSelected: (_) => _toggleHashtag(tag),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          PaperCard(
            onTap: _pickImage,
            child: Row(
              children: [
                const Icon(Icons.photo_library_outlined,
                    color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _imagePaths.isEmpty
                        ? 'Đính kèm ảnh từ thiết bị'
                        : 'Đã đính kèm ${_imagePaths.length} ảnh',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const Text(
                  '+ Thêm ảnh',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (_imagePaths.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _imagePaths.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(_imagePaths[idx]),
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _imagePaths.removeAt(idx)),
                          child: const CircleAvatar(
                            radius: 11,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.close,
                                size: 13, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 14),
          PaperCard(
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _selectedTopic,
                  decoration: const InputDecoration(
                    labelText: 'Chủ đề bài viết',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                  ),
                  items: _topics
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedTopic = v);
                  },
                ),
                const Divider(),
                DropdownButtonFormField<String>(
                  initialValue: _selectedVisibility,
                  decoration: const InputDecoration(
                    labelText: 'Ai có thể xem?',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                  ),
                  items: _visibilities
                      .map(
                        (v) =>
                            DropdownMenuItem(value: v.$1, child: Text(v.$2)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedVisibility = v);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
