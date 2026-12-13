import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/user_avatar.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../chat/presentation/controllers/chat_controller.dart';
import '../../domain/entities/feed_entities.dart';
import '../controllers/feed_controller.dart';

/// Màn hình Tìm kiếm & Bộ lọc tìm kiếm (Paper & Coffee hiện đại: pill search gộp header, danh sách full-width, bottom sheet segmented).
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

  List<({String key, String label})> _activeBadges(
    SearchFilter f,
    String userClass,
  ) {
    final list = <({String key, String label})>[];
    if (f.contentType == 'post') {
      list.add((key: 'contentType', label: 'Bài viết'));
    } else if (f.contentType == 'document') {
      list.add((key: 'contentType', label: 'Tài liệu'));
    }
    if (f.timeRange == 'today') {
      list.add((key: 'timeRange', label: 'Hôm nay'));
    } else if (f.timeRange == 'week') {
      list.add((key: 'timeRange', label: 'Tuần này'));
    }
    if (f.classOnly) {
      list.add((
        key: 'classOnly',
        label: userClass.isNotEmpty ? 'Trong lớp $userClass' : 'Trong lớp tôi',
      ));
    }
    if (f.savedOnly) {
      list.add((key: 'savedOnly', label: 'Đã lưu'));
    }
    if (f.withAttachmentOnly) {
      list.add((key: 'withAttachmentOnly', label: 'Có đính kèm'));
    }
    return list;
  }

  void _removeFilterKey(String key) {
    final current = ref.read(searchControllerProvider).filter;
    final next = switch (key) {
      'contentType' => current.copyWith(contentType: 'all'),
      'timeRange' => current.copyWith(timeRange: 'any'),
      'classOnly' => current.copyWith(classOnly: false),
      'savedOnly' => current.copyWith(savedOnly: false),
      'withAttachmentOnly' => current.copyWith(withAttachmentOnly: false),
      _ => current,
    };
    ref.read(searchControllerProvider.notifier).runSearch(
          query: _queryController.text,
          filter: next,
        );
  }

  void _openFilterSheet(String userClass) {
    var draft = ref.read(searchControllerProvider).filter;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final canvas = isDark ? AppColors.darkBgMain : AppColors.bgMain;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: secondaryText.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Text(
                          'Bộ lọc tìm kiếm',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          key: const Key('filter_reset_button'),
                          onPressed: () => setModalState(
                            () => draft = const SearchFilter(),
                          ),
                          child: Text(
                            'Đặt lại',
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Loại nội dung',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _FilterSegmentedBar(
                      selectedValue: draft.contentType,
                      options: const [
                        ('all', 'Tất cả'),
                        ('post', 'Bài viết'),
                        ('document', 'Tài liệu'),
                      ],
                      onChanged: (v) => setModalState(
                        () => draft = draft.copyWith(contentType: v),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Thời gian',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _FilterSegmentedBar(
                      selectedValue: draft.timeRange,
                      options: const [
                        ('any', 'Bất kỳ'),
                        ('today', 'Hôm nay'),
                        ('week', 'Tuần này'),
                      ],
                      onChanged: (v) => setModalState(
                        () => draft = draft.copyWith(timeRange: v),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: canvas,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: borderColor),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            title: Text(
                              userClass.isNotEmpty
                                  ? 'Trong lớp $userClass'
                                  : 'Trong lớp của tôi',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              'Ưu tiên bài viết và bạn cùng lớp',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryText,
                              ),
                            ),
                            value: draft.classOnly,
                            activeThumbColor: primary,
                            onChanged: (v) => setModalState(
                              () => draft = draft.copyWith(classOnly: v),
                            ),
                          ),
                          Divider(
                              height: 1, thickness: 0.8, color: borderColor),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            title: const Text(
                              'Nội dung đã lưu',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              'Chỉ tìm trong kho đã lưu',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryText,
                              ),
                            ),
                            value: draft.savedOnly,
                            activeThumbColor: primary,
                            onChanged: (v) => setModalState(
                              () => draft = draft.copyWith(savedOnly: v),
                            ),
                          ),
                          Divider(
                              height: 1, thickness: 0.8, color: borderColor),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            title: const Text(
                              'Có tệp đính kèm',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              'Ảnh, PDF hoặc tài liệu học tập',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: secondaryText,
                              ),
                            ),
                            value: draft.withAttachmentOnly,
                            activeThumbColor: primary,
                            onChanged: (v) => setModalState(
                              () =>
                                  draft = draft.copyWith(withAttachmentOnly: v),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      key: const Key('filter_apply_button'),
                      style: ElevatedButton.styleFrom(
                        shape: const StadiumBorder(),
                      ),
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
              ),
            );
          },
        );
      },
    );
  }

  _ResultBadgeStyle _resultStyle(String type, bool isDark) {
    return switch (type) {
      'person' => _ResultBadgeStyle(
          icon: Icons.person_outline_rounded,
          background:
              isDark ? const Color(0xFF263324) : const Color(0xFFE8F0E3),
          foreground:
              isDark ? const Color(0xFF8FB57E) : const Color(0xFF5E7A52),
        ),
      'document' => _ResultBadgeStyle(
          icon: Icons.description_outlined,
          background:
              isDark ? const Color(0xFF2A3038) : const Color(0xFFEAECEF),
          foreground:
              isDark ? const Color(0xFF9CB2CE) : const Color(0xFF4F5D75),
        ),
      _ => _ResultBadgeStyle(
          icon: Icons.article_outlined,
          background:
              isDark ? const Color(0xFF3A2E24) : const Color(0xFFEFE3D4),
          foreground: isDark ? const Color(0xFFD7A37B) : AppColors.primary,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final softTrack =
        isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF1E9DF);
    final warmPill =
        isDark ? const Color(0xFF352B23) : const Color(0xFFF4E8DB);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    final state = ref.watch(searchControllerProvider);
    final userClass =
        (ref.watch(authControllerProvider).user?.className ?? '').trim();
    final friends = ref.watch(friendsControllerProvider).acceptedFriends;
    final activeBadges = _activeBadges(state.filter, userClass);

    return Scaffold(
      body: Column(
        children: [
          // Thanh tìm kiếm tích hợp gộp lên đầu màn hình
          Container(
            decoration: BoxDecoration(
              color: surface,
              border: Border(
                bottom: BorderSide(color: borderColor, width: 0.8),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 10),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Quay lại',
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: softTrack,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: borderColor, width: 0.8),
                        ),
                        child: TextField(
                          key: const Key('search_query_input'),
                          controller: _queryController,
                          textInputAction: TextInputAction.search,
                          onChanged: (v) {
                            setState(() {});
                            ref
                                .read(searchControllerProvider.notifier)
                                .runSearch(query: v);
                          },
                          onSubmitted: (v) => ref
                              .read(searchControllerProvider.notifier)
                              .runSearch(query: v, saveToHistory: true),
                          style: const TextStyle(fontSize: 13.5),
                          decoration: InputDecoration(
                            hintText: 'Tìm người, bài viết, tài liệu...',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: secondaryText,
                            ),
                            filled: false,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: secondaryText,
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 38,
                              minHeight: 38,
                            ),
                            suffixIcon: _queryController.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 17,
                                      color: secondaryText,
                                    ),
                                    onPressed: () {
                                      _queryController.clear();
                                      setState(() {});
                                      ref
                                          .read(
                                              searchControllerProvider.notifier)
                                          .runSearch(query: '');
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Material(
                          color: activeBadges.isNotEmpty ? primary : softTrack,
                          shape: CircleBorder(
                            side: BorderSide(
                              color: activeBadges.isNotEmpty
                                  ? primary
                                  : borderColor,
                              width: 0.8,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            key: const Key('search_filter_button'),
                            onTap: () => _openFilterSheet(userClass),
                            customBorder: const CircleBorder(),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.tune_rounded,
                                size: 19,
                                color: activeBadges.isNotEmpty
                                    ? (isDark
                                        ? AppColors.darkBgMain
                                        : Colors.white)
                                    : (isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.textPrimary),
                              ),
                            ),
                          ),
                        ),
                        if (activeBadges.isNotEmpty)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: primary, width: 1),
                              ),
                              child: Text(
                                '${activeBadges.length}',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: primary,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (activeBadges.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final badge in activeBadges)
                    InkWell(
                      onTap: () => _removeFilterKey(badge.key),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: warmPill,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              badge.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.close_rounded, size: 13, color: primary),
                          ],
                        ),
                      ),
                    ),
                  TextButton(
                    onPressed: () =>
                        ref.read(searchControllerProvider.notifier).runSearch(
                              query: _queryController.text,
                              filter: const SearchFilter(),
                            ),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Xóa lọc',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (!state.isSearching) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: Row(
                      children: [
                        Text(
                          'TÌM KIẾM GẦN ĐÂY',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: secondaryText,
                          ),
                        ),
                        const Spacer(),
                        if (state.history.isNotEmpty)
                          GestureDetector(
                            onTap: () => ref
                                .read(searchControllerProvider.notifier)
                                .clearHistory(),
                            child: Text(
                              'Xóa tất cả',
                              style: TextStyle(
                                color: primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (state.history.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                      child: Text(
                        'Chưa có lịch sử tìm kiếm.',
                        style: TextStyle(fontSize: 12.5, color: secondaryText),
                      ),
                    )
                  else
                    for (var i = 0; i < state.history.length; i++) ...[
                      InkWell(
                        onTap: () {
                          final q = state.history[i];
                          _queryController.text = q;
                          setState(() {});
                          ref
                              .read(searchControllerProvider.notifier)
                              .runSearch(query: q, saveToHistory: true);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 18,
                                color: secondaryText,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  state.history[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13.5),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => ref
                                    .read(searchControllerProvider.notifier)
                                    .removeHistoryItem(state.history[i]),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (i < state.history.length - 1)
                        Divider(
                          height: 1,
                          thickness: 0.8,
                          indent: 46,
                          color: borderColor,
                        ),
                    ],
                  if (friends.isNotEmpty) ...[
                    Divider(height: 18, thickness: 1, color: borderColor),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                      child: Text(
                        'BẠN BÈ VKU',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: secondaryText,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 78,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: friends.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 16),
                        itemBuilder: (_, idx) {
                          final f = friends[idx];
                          final shortName = f.fullName.split(' ').last;
                          return GestureDetector(
                            onTap: () {
                              _queryController.text = f.fullName;
                              setState(() {});
                              ref
                                  .read(searchControllerProvider.notifier)
                                  .runSearch(
                                    query: f.fullName,
                                    saveToHistory: true,
                                  );
                            },
                            child: Column(
                              children: [
                                LiveUserAvatar(
                                  userId: f.peerId,
                                  fallbackName: f.fullName,
                                  radius: 23,
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  width: 58,
                                  child: Text(
                                    shortName,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ] else if (state.isLoading) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ] else if (state.results.isEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    child: EmptyStateView(
                      icon: Icons.search_off_rounded,
                      title: 'Không tìm thấy kết quả phù hợp',
                      subtitle:
                          'Thử từ khóa khác hoặc nới lỏng bộ lọc tìm kiếm.',
                    ),
                  ),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Text(
                      '${state.results.length} kết quả tìm thấy',
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (var i = 0; i < state.results.length; i++) ...[
                    Builder(
                      builder: (_) {
                        final item = state.results[i];
                        final style = _resultStyle(item.type, isDark);
                        return InkWell(
                          onTap: () {
                            if (item.targetRoute.startsWith('/feed/') ||
                                item.targetRoute.startsWith('/chat/')) {
                              context.push(item.targetRoute);
                            } else {
                              context.go(item.targetRoute);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: style.background,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    style.icon,
                                    size: 19,
                                    color: style.foreground,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: secondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: secondaryText.withValues(alpha: 0.6),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    if (i < state.results.length - 1)
                      Divider(height: 1, thickness: 0.8, color: borderColor),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSegmentedBar extends StatelessWidget {
  final String selectedValue;
  final List<(String, String)> options;
  final ValueChanged<String> onChanged;

  const _FilterSegmentedBar({
    required this.selectedValue,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor =
        isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft;
    final activeColor = isDark ? AppColors.darkSurface : AppColors.bgWhite;
    final activeText =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final inactiveText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
          width: 0.8,
        ),
      ),
      child: Row(
        children: options.map((entry) {
          final active = selectedValue == entry.$1;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(entry.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: active ? activeColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                alignment: Alignment.center,
                child: Text(
                  entry.$2,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? activeText : inactiveText,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ResultBadgeStyle {
  final IconData icon;
  final Color background;
  final Color foreground;

  const _ResultBadgeStyle({
    required this.icon,
    required this.background,
    required this.foreground,
  });
}
