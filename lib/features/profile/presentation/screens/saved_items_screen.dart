import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../controllers/profile_controller.dart';

/// Màn hình 08.04 - Kho nội dung đã lưu (Tất cả / Bài viết / Tài liệu / Liên kết).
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
    final titleCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    var itemType = 'document';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thêm vào kho nội dung đã lưu',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'document', label: Text('Tài liệu')),
                    ButtonSegment(value: 'link', label: Text('Liên kết')),
                    ButtonSegment(value: 'post', label: Text('Bài viết')),
                  ],
                  selected: {itemType},
                  onSelectionChanged: (s) =>
                      setModalState(() => itemType = s.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Tiêu đề *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subCtrl,
                  decoration: const InputDecoration(labelText: 'Mô tả ngắn'),
                ),
                if (itemType == 'link') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'URL liên kết',
                      hintText: 'https://...',
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final err = await ref
                        .read(profileControllerProvider.notifier)
                        .addSavedItem(
                          itemType: itemType,
                          title: titleCtrl.text.trim(),
                          subtitle: subCtrl.text.trim(),
                          url: urlCtrl.text.trim(),
                        );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(err)),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Lưu mục này'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    subCtrl.dispose();
    urlCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
      appBar: AppBar(title: const Text('Kho nội dung đã lưu')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
        foregroundColor: isDark ? AppColors.darkBgMain : Colors.white,
        onPressed: _showAddItemDialog,
        icon: const Icon(Icons.bookmark_add_outlined),
        label: const Text('Lưu mục mới'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Tìm bài viết, tài liệu, liên kết...',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              scrollDirection: Axis.horizontal,
              children: [
                for (final pair in const [
                  ('all', 'Tất cả'),
                  ('post', 'Bài viết'),
                  ('document', 'Tài liệu'),
                  ('link', 'Liên kết'),
                ]) ...[
                  ChoiceChip(
                    label: Text(pair.$2),
                    selected: _typeFilter == pair.$1,
                    onSelected: (_) => setState(() => _typeFilter = pair.$1),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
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
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final item = filtered[i];
                      final icon = switch (item.itemType) {
                        'document' => Icons.description_outlined,
                        'link' => Icons.link_rounded,
                        _ => Icons.article_outlined,
                      };
                      return PaperCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: isDark
                                ? AppColors.darkSurfaceElevated
                                : AppColors.bgWarm,
                            child: Icon(icon, color: AppColors.primary),
                          ),
                          title: Text(
                            item.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            item.subtitle.isNotEmpty
                                ? item.subtitle
                                : (item.url ?? item.itemType),
                          ),
                          trailing: IconButton(
                            onPressed: () => ref
                                .read(profileControllerProvider.notifier)
                                .removeSavedItem(item.id),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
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
