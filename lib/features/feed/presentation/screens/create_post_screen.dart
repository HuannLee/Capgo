import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../controllers/feed_controller.dart';

/// Màn hình Tạo bài viết (Paper & Coffee hiện đại: vùng viết tràn thoáng, chọn đối tượng inline, tự thêm #hashtag).
class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _contentController = TextEditingController();
  final _hashtagController = TextEditingController();
  final _hashtagFocusNode = FocusNode();
  final List<String> _hashtags = [];
  final List<String> _imagePaths = [];
  final String _selectedTopic = 'Chia sẻ học tập';
  String _selectedVisibility = 'public';
  bool _showHashtagPanel = false;
  bool _isSubmitting = false;

  static const _suggestedTags = [
    'CapGo',
    'VKU',
    'UIUX',
    'HocCungNhau',
  ];

  static const _visibilities = [
    (
      'public',
      'Công khai',
      'Tất cả sinh viên VKU',
      Icons.public_rounded,
    ),
    (
      'friends',
      'Bạn bè',
      'Chỉ những người đã kết bạn',
      Icons.people_outline_rounded,
    ),
    (
      'class',
      'Cùng lớp',
      'Sinh viên cùng lớp sinh hoạt',
      Icons.school_outlined,
    ),
    (
      'group',
      'Nhóm',
      'Thành viên trong nhóm học tập',
      Icons.groups_outlined,
    ),
  ];

  @override
  void dispose() {
    _contentController.dispose();
    _hashtagController.dispose();
    _hashtagFocusNode.dispose();
    super.dispose();
  }

  (String, String, String, IconData) _currentVisibilityMeta() {
    for (final v in _visibilities) {
      if (v.$1 == _selectedVisibility) return v;
    }
    return _visibilities.first;
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() => _imagePaths.add(picked.path));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể chọn ảnh: $e')),
      );
    }
  }

  void _toggleHashtag(String tag) {
    final normalized = tag.trim().toLowerCase();
    setState(() {
      final existingIdx =
          _hashtags.indexWhere((t) => t.toLowerCase() == normalized);
      if (existingIdx >= 0) {
        _hashtags.removeAt(existingIdx);
      } else {
        _hashtags.add(tag.trim());
      }
    });
  }

  void _addCustomHashtag() {
    final cleaned =
        _hashtagController.text.trim().replaceAll(RegExp(r'[#\s]+'), '');
    if (cleaned.isEmpty) return;
    setState(() {
      final exists = _hashtags.any(
        (t) => t.toLowerCase() == cleaned.toLowerCase(),
      );
      if (!exists) {
        _hashtags.add(cleaned);
      }
      _hashtagController.clear();
    });
  }

  void _openVisibilitySheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final soft = isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft;
    final warmPill =
        isDark ? const Color(0xFF352B23) : const Color(0xFFF4E8DB);
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: secondaryText.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const Text(
                'Ai có thể xem bài viết này?',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              for (final item in _visibilities) ...[
                Material(
                  color: item.$1 == _selectedVisibility
                      ? warmPill
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      setState(() => _selectedVisibility = item.$1);
                      Navigator.of(ctx).pop();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: soft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(item.$4, size: 18, color: primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.$2,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  item.$3,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (item.$1 == _selectedVisibility)
                            Icon(Icons.check_rounded, size: 19, color: primary),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ],
          ),
        ),
      ),
    );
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

  void _showEmptyValidationDialog({String? customMessage}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.bgMain,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
          style: TextStyle(
            fontSize: 13,
            color:
                isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Tiếp tục soạn bài',
              style: TextStyle(
                color: isDark ? AppColors.darkPrimary : AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.bgMain,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
        content: Text(
          'Nội dung và ảnh đính kèm đã được lưu. Bạn có thể tiếp tục khám phá bảng tin.',
          style: TextStyle(
            fontSize: 13,
            color:
                isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
          ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final softTrack =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1E9DF);
    final warmPill =
        isDark ? const Color(0xFF352B23) : const Color(0xFFF4E8DB);

    final user = ref.watch(authControllerProvider).user;
    final visMeta = _currentVisibilityMeta();
    final hasContent =
        _contentController.text.trim().isNotEmpty || _imagePaths.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Đóng',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Tạo bài viết',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              key: const Key('create_post_submit'),
              onPressed: _isSubmitting ? null : _submit,
              style: TextButton.styleFrom(
                backgroundColor:
                    hasContent ? primary : primary.withValues(alpha: 0.45),
                foregroundColor: isDark ? AppColors.darkBgMain : Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                shape: const StadiumBorder(),
              ),
              child: Text(
                _isSubmitting ? 'Đang đăng...' : 'Đăng bài',
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 0.8, color: borderColor),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              children: [
                Row(
                  children: [
                    LiveUserAvatar(
                      userId: user?.id,
                      avatarUrl: user?.avatarUrl,
                      fallbackName: user?.fullName ?? 'Nguyễn An',
                      radius: 21,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? 'Nguyễn An',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          InkWell(
                            key: const Key('create_post_visibility_pill'),
                            onTap: _openVisibilitySheet,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: warmPill,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: borderColor,
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(visMeta.$4, size: 13.5, color: primary),
                                  const SizedBox(width: 5),
                                  Text(
                                    visMeta.$2,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 15,
                                    color: primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('create_post_content'),
                  controller: _contentController,
                  maxLines: null,
                  minLines: 4,
                  maxLength: 500,
                  onChanged: (_) => setState(() {}),
                  buildCounter: (
                    _, {
                    required currentLength,
                    required isFocused,
                    required maxLength,
                  }) =>
                      null,
                  style: const TextStyle(fontSize: 15.5, height: 1.5),
                  decoration: InputDecoration(
                    hintText: 'Hôm nay bạn muốn chia sẻ điều gì?',
                    hintStyle: TextStyle(
                      fontSize: 15.5,
                      color: secondaryText.withValues(alpha: 0.65),
                    ),
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),

                if (_imagePaths.length == 1) ...[
                  const SizedBox(height: 12),
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: capGoImage(
                          _imagePaths.first,
                          height: 205,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 10,
                        top: 10,
                        child: GestureDetector(
                          onTap: () => setState(() => _imagePaths.clear()),
                          child: const CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.black54,
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (_imagePaths.length > 1) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 140,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _imagePaths.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) => Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: capGoImage(
                              _imagePaths[idx],
                              width: 140,
                              height: 140,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: 6,
                            top: 6,
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _imagePaths.removeAt(idx)),
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.black54,
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                if (_hashtags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: _hashtags.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: warmPill,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: primary.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '#$tag',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                            const SizedBox(width: 5),
                            GestureDetector(
                              key: Key('remove_tag_$tag'),
                              onTap: () => _toggleHashtag(tag),
                              child: Icon(
                                Icons.close_rounded,
                                size: 14,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],

                if (_showHashtagPanel) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const Key('custom_hashtag_input'),
                                controller: _hashtagController,
                                focusNode: _hashtagFocusNode,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _addCustomHashtag(),
                                decoration: InputDecoration(
                                  prefixText: '# ',
                                  prefixStyle: TextStyle(
                                    color: primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  hintText: 'Tự nhập hashtag mới...',
                                  filled: true,
                                  fillColor: softTrack,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide:
                                        BorderSide(color: primary, width: 1),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              key: const Key('custom_hashtag_add'),
                              onPressed: _addCustomHashtag,
                              style: TextButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: isDark
                                    ? AppColors.darkBgMain
                                    : Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Thêm',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _suggestedTags.map((tag) {
                            final active = _hashtags.any(
                              (t) => t.toLowerCase() == tag.toLowerCase(),
                            );
                            return InkWell(
                              onTap: () => _toggleHashtag(tag),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: active ? warmPill : softTrack,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: active ? primary : borderColor,
                                  ),
                                ),
                                child: Text(
                                  '#$tag',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: active ? primary : secondaryText,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: surface,
                border: Border(
                  top: BorderSide(color: borderColor, width: 0.8),
                ),
              ),
              child: Row(
                children: [
                  _ToolbarChip(
                    icon: Icons.photo_library_outlined,
                    label: 'Ảnh',
                    background: softTrack,
                    foreground:
                        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    onTap: () => _pickImage(ImageSource.gallery),
                  ),
                  const SizedBox(width: 8),
                  _ToolbarChip(
                    icon: Icons.camera_alt_outlined,
                    label: 'Chụp',
                    background: softTrack,
                    foreground:
                        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    onTap: () => _pickImage(ImageSource.camera),
                  ),
                  const SizedBox(width: 8),
                  _ToolbarChip(
                    key: const Key('toolbar_hashtag_toggle'),
                    icon: Icons.tag_rounded,
                    label: 'Hashtag',
                    background: _showHashtagPanel ? warmPill : softTrack,
                    foreground: _showHashtagPanel
                        ? primary
                        : (isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.textPrimary),
                    onTap: () => setState(() {
                      _showHashtagPanel = !_showHashtagPanel;
                      if (_showHashtagPanel) {
                        Future.microtask(() => _hashtagFocusNode.requestFocus());
                      }
                    }),
                  ),
                  const Spacer(),
                  Text(
                    '${_contentController.text.length}/500',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _ToolbarChip({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
