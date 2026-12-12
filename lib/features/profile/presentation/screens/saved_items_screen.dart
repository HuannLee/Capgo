import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../controllers/profile_controller.dart';

/// Kho nội dung đã lưu (Tất cả / Bài viết / Tài liệu / Liên kết).
class SavedItemsScreen extends ConsumerStatefulWidget {
  const SavedItemsScreen({super.key});

  @override
  ConsumerState<SavedItemsScreen> createState() => _SavedItemsScreenState();
}

class _SavedItemsScreenState extends ConsumerState<SavedItemsScreen> {
  final _searchCtrl = TextEditingController();
  String _typeFilter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddItemDialog() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddSavedItemSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final softFill =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF2EAE0);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final primaryOnFill = isDark ? AppColors.darkBgMain : AppColors.bgWhite;
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;
    final dividerColor = textPrimary.withValues(alpha: 0.08);

    final items =
        ref.watch(profileControllerProvider).bundle?.savedItems ?? const [];
    final q = _searchCtrl.text.trim().toLowerCase();

    final filtered = items.where((item) {
      if (_typeFilter != 'all' && item.itemType != _typeFilter) return false;
      if (q.isNotEmpty) {
        final hay = '${item.title} ${item.subtitle}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Kho nội dung đã lưu',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primary,
        foregroundColor: primaryOnFill,
        elevation: 2,
        shape: const StadiumBorder(),
        onPressed: _showAddItemDialog,
        icon: const Icon(Icons.bookmark_add_outlined),
        label: const Text(
          'Lưu mục mới',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // Pill Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              style: TextStyle(fontSize: 13.5, color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Tìm bài viết, tài liệu, liên kết...',
                hintStyle: TextStyle(color: hintText, fontSize: 13),
                filled: true,
                fillColor: softFill,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 19,
                  color: hintText,
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: secondaryText,
                        ),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(
                    color: primary.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          ),

          // Type Filter Pill Bar
          SizedBox(
            height: 38,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                for (final pair in const [
                  ('all', 'Tất cả'),
                  ('post', 'Bài viết'),
                  ('document', 'Tài liệu'),
                  ('link', 'Liên kết'),
                ]) ...[
                  GestureDetector(
                    onTap: () => setState(() => _typeFilter = pair.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _typeFilter == pair.$1 ? primary : softFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _typeFilter == pair.$1 ? primary : borderColor,
                          width: 0.9,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        pair.$2,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: _typeFilter == pair.$1
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: _typeFilter == pair.$1
                              ? primaryOnFill
                              : secondaryText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10),
          Divider(height: 1, thickness: 1, color: dividerColor),

          // Saved Items List
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: Icons.bookmark_border,
                    title: 'Không có nội dung đã lưu',
                    subtitle:
                        'Lưu bài viết từ Bảng tin hoặc thêm nhanh tài liệu học tập.',
                    actionLabel: 'Thêm mục lưu mới',
                    onAction: _showAddItemDialog,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(top: 4, bottom: 92),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 1,
                      indent: 68,
                      endIndent: 16,
                      color: dividerColor,
                    ),
                    itemBuilder: (_, i) {
                      final item = filtered[i];
                      final icon = switch (item.itemType) {
                        'document' => Icons.description_outlined,
                        'link' => Icons.link_rounded,
                        _ => Icons.article_outlined,
                      };
                      final typeLabel = switch (item.itemType) {
                        'document' => 'Tài liệu',
                        'link' => 'Liên kết',
                        _ => 'Bài viết',
                      };
                      final subtitleText = item.subtitle.isNotEmpty
                          ? item.subtitle
                          : (item.url != null && item.url!.isNotEmpty
                              ? item.url!
                              : typeLabel);

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: softFill,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: borderColor,
                                  width: 0.8,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(icon, size: 20, color: primary),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitleText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Xóa',
                              onPressed: () => ref
                                  .read(profileControllerProvider.notifier)
                                  .removeSavedItem(item.id),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 19,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _AddSavedItemSheet extends ConsumerStatefulWidget {
  const _AddSavedItemSheet();

  @override
  ConsumerState<_AddSavedItemSheet> createState() => _AddSavedItemSheetState();
}

class _AddSavedItemSheetState extends ConsumerState<_AddSavedItemSheet> {
  final _titleCtrl = TextEditingController();
  final _subCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  String _itemType = 'document';

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
    String? hintText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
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

    const typeOptions = [
      ('document', 'Tài liệu'),
      ('link', 'Liên kết'),
      ('post', 'Bài viết'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            MediaQuery.of(context).viewInsets.bottom + 18,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: borderColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Thêm vào kho nội dung đã lưu',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: softFill,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor, width: 0.8),
                  ),
                  child: Row(
                    children: typeOptions.map((entry) {
                      final active = _itemType == entry.$1;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _itemType = entry.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOut,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? surface : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: active
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: isDark ? 0.28 : 0.07,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              entry.$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w600,
                                color: active ? textPrimary : secondaryText,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Tiêu đề *',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _subCtrl,
                  style: TextStyle(fontSize: 14, color: textPrimary),
                  decoration: _fieldDecoration(
                    labelText: 'Mô tả ngắn',
                    fillColor: softFill,
                    borderColor: borderColor,
                    primary: primary,
                    secondaryText: secondaryText,
                  ),
                ),
                if (_itemType == 'link') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _urlCtrl,
                    style: TextStyle(fontSize: 14, color: textPrimary),
                    decoration: _fieldDecoration(
                      labelText: 'URL liên kết',
                      hintText: 'https://...',
                      fillColor: softFill,
                      borderColor: borderColor,
                      primary: primary,
                      secondaryText: secondaryText,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final err = await ref
                          .read(profileControllerProvider.notifier)
                          .addSavedItem(
                            itemType: _itemType,
                            title: _titleCtrl.text.trim(),
                            subtitle: _subCtrl.text.trim(),
                            url: _urlCtrl.text.trim(),
                          );
                      if (!context.mounted) return;
                      if (err != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(err)),
                        );
                        return;
                      }
                      Navigator.of(context).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: primaryOnFill,
                      minimumSize: const Size(double.infinity, 48),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Lưu mục này',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}