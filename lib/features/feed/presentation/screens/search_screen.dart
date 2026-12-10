import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../controllers/feed_controller.dart';

/// Màn hình 02.04 (Tìm kiếm bài viết) & 02.05 (Bộ lọc tìm kiếm).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _queryController = TextEditingController();

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  /// BottomSheet 02.05 - Bộ lọc tìm kiếm
  void _openFilterSheet() {
    var draft = ref.read(searchControllerProvider).filter;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bgMain,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bộ lọc tìm kiếm',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Trong lớp của tôi'),
                    subtitle:
                        const Text('Ưu tiên nội dung CNTT 24A'),
                    value: draft.classOnly,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) =>
                        setModalState(() => draft = draft.copyWith(classOnly: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Nội dung đã lưu'),
                    subtitle: const Text('Chỉ tìm trong danh sách đã lưu'),
                    value: draft.savedOnly,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) =>
                        setModalState(() => draft = draft.copyWith(savedOnly: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Có tệp đính kèm'),
                    subtitle: const Text('Ảnh, PDF và tài liệu học tập'),
                    value: draft.withAttachmentOnly,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) => setModalState(
                      () => draft = draft.copyWith(withAttachmentOnly: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Loại nội dung',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ('all', 'Tất cả'),
                      ('post', 'Bài viết'),
                      ('document', 'Tài liệu'),
                    ].map((opt) {
                      return ChoiceChip(
                        label: Text(opt.$2),
                        selected: draft.contentType == opt.$1,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: draft.contentType == opt.$1
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                        onSelected: (_) => setModalState(
                          () => draft = draft.copyWith(contentType: opt.$1),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text('Thời gian',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ('any', 'Bất kỳ lúc nào'),
                      ('today', 'Hôm nay'),
                      ('week', 'Tuần này'),
                    ].map((opt) {
                      return ChoiceChip(
                        label: Text(opt.$2),
                        selected: draft.timeRange == opt.$1,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: draft.timeRange == opt.$1
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                        onSelected: (_) => setModalState(
                          () => draft = draft.copyWith(timeRange: opt.$1),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      ref.read(searchControllerProvider.notifier).runSearch(
                            query: _queryController.text,
                            filter: draft,
                          );
                    },
                    child: const Text('Áp dụng bộ lọc'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tìm kiếm')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _queryController,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) => ref
                      .read(searchControllerProvider.notifier)
                      .runSearch(query: v),
                  onSubmitted: (v) => ref
                      .read(searchControllerProvider.notifier)
                      .runSearch(query: v, saveToHistory: true),
                  decoration: InputDecoration(
                    hintText: 'Tìm người, bài viết hoặc tài liệu',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _queryController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _queryController.clear();
                              ref
                                  .read(searchControllerProvider.notifier)
                                  .runSearch(query: '');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Bộ lọc tìm kiếm',
                style: IconButton.styleFrom(
                  backgroundColor: state.filter.hasActiveFilters
                      ? AppColors.primary
                      : AppColors.bgWarm,
                  foregroundColor: state.filter.hasActiveFilters
                      ? Colors.white
                      : AppColors.primary,
                ),
                onPressed: _openFilterSheet,
                icon: const Icon(Icons.tune),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (!state.isSearching) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tìm kiếm gần đây',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                if (state.history.isNotEmpty)
                  TextButton(
                    onPressed: () => ref
                        .read(searchControllerProvider.notifier)
                        .clearHistory(),
                    child: const Text(
                      'Xóa lịch sử',
                      style:
                          TextStyle(color: AppColors.primary, fontSize: 12),
                    ),
                  ),
              ],
            ),
            if (state.history.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Chưa có lịch sử tìm kiếm.',
                  style:
                      TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              )
            else
              for (final q in state.history)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.history,
                      size: 18, color: AppColors.textSecondary),
                  title: Text(q, style: const TextStyle(fontSize: 13)),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: () => ref
                        .read(searchControllerProvider.notifier)
                        .removeHistoryItem(q),
                  ),
                  onTap: () {
                    _queryController.text = q;
                    ref
                        .read(searchControllerProvider.notifier)
                        .runSearch(query: q, saveToHistory: true);
                  },
                ),
            const SizedBox(height: 16),
            const Text(
              'Người liên hệ gần đây',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: ['Minh Anh', 'Tuấn', 'Linh', 'Huy', 'Mai'].map((name) {
                return GestureDetector(
                  onTap: () {
                    _queryController.text = name;
                    ref
                        .read(searchControllerProvider.notifier)
                        .runSearch(query: name, saveToHistory: true);
                  },
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.bgWarm,
                        child: Text(
                          name[0],
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(name, style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            const Center(
              child: Text(
                'Tìm một điều hữu ích.\nChia sẻ với một người bạn.',
                textAlign: TextAlign.center,
                style:
                    TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
            ),
          ] else if (state.isLoading) ...[
            const Center(child: CircularProgressIndicator()),
          ] else if (state.results.isEmpty) ...[
            const EmptyStateView(
              icon: Icons.search_off,
              title: 'Không tìm thấy kết quả phù hợp',
              subtitle: 'Thử từ khóa khác hoặc nới lỏng bộ lọc tìm kiếm.',
            ),
          ] else ...[
            Text(
              '${state.results.length} kết quả tìm thấy',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            for (final item in state.results) ...[
              PaperCard(
                onTap: () {
                  if (item.targetRoute.startsWith('/feed/')) {
                    context.push(item.targetRoute);
                  } else {
                    context.go(item.targetRoute);
                  }
                },
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.bgWarm,
                    child: Icon(
                      item.type == 'person'
                          ? Icons.person_outline
                          : (item.type == 'document'
                              ? Icons.description_outlined
                              : Icons.article_outlined),
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(item.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  subtitle: Text(
                    item.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }
}
