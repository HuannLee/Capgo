import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/study_deadline.dart';
import '../providers/study_deadline_providers.dart';
import '../study_deadline_labels.dart';
import '../widgets/study_deadline_tile.dart';

class StudyDeadlinesScreen extends ConsumerStatefulWidget {
  const StudyDeadlinesScreen({super.key, this.clock = DateTime.now});

  final DateTime Function() clock;

  @override
  ConsumerState<StudyDeadlinesScreen> createState() =>
      _StudyDeadlinesScreenState();
}

class _StudyDeadlinesScreenState extends ConsumerState<StudyDeadlinesScreen> {
  final _searchCtrl = TextEditingController();
  late DeadlineWeek _week;
  bool _showAll = false;
  String _query = '';
  DeadlineStatus? _status;

  @override
  void initState() {
    super.initState();
    _week = DeadlineWeek.containing(widget.clock());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration({
    required String labelText,
    required Color fillColor,
    required Color borderColor,
    required Color primary,
    required Color secondaryText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(fontSize: 13, color: secondaryText),
      filled: true,
      fillColor: fillColor,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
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
    final textPrimary =
        isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final hintText = isDark ? const Color(0xFF87796E) : AppColors.textHint;

    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );

    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Deadline & bài tập',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: textPrimary,
          ),
        ),
      ),
      body: userId == null
          ? Center(
              child: Text(
                'Đăng nhập để xem deadline.',
                style: TextStyle(fontSize: 14, color: secondaryText),
              ),
            )
          : Column(
              children: [
                // Filter & Week Control Card
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _DeadlineModeSegmentedBar(
                          showAll: _showAll,
                          trackColor: softFill,
                          activeColor: surface,
                          borderColor: borderColor,
                          activeText: textPrimary,
                          inactiveText: secondaryText,
                          isDark: isDark,
                          onSelect: (value) => setState(() => _showAll = value),
                        ),
                        if (!_showAll) ...[
                          const SizedBox(height: 12),
                          Text(
                            '${DateFormat('dd/MM/yyyy').format(_week.start)} – '
                            '${DateFormat('dd/MM/yyyy').format(_week.sunday)}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: primary,
                                  backgroundColor: softFill,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: const StadiumBorder(),
                                ),
                                icon: const Icon(
                                  Icons.chevron_left_rounded,
                                  size: 18,
                                ),
                                onPressed: () =>
                                    setState(() => _week = _week.shift(-1)),
                                label: const Text(
                                  'Tuần trước',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: primary,
                                  backgroundColor: softFill,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: const StadiumBorder(),
                                ),
                                iconAlignment: IconAlignment.end,
                                icon: const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                ),
                                onPressed: () =>
                                    setState(() => _week = _week.shift(1)),
                                label: const Text(
                                  'Tuần sau',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: _searchCtrl,
                          style: TextStyle(fontSize: 13.5, color: textPrimary),
                          decoration: _fieldDecoration(
                            labelText: 'Tìm theo tên bài',
                            fillColor: softFill,
                            borderColor: borderColor,
                            primary: primary,
                            secondaryText: secondaryText,
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: hintText,
                            ),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Xóa tìm kiếm',
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 17,
                                      color: secondaryText,
                                    ),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _query = '');
                                    },
                                  ),
                          ),
                          onChanged: (value) => setState(() => _query = value),
                        ),
                        const SizedBox(height: 10),
                        InputDecorator(
                          decoration: _fieldDecoration(
                            labelText: 'Trạng thái',
                            fillColor: softFill,
                            borderColor: borderColor,
                            primary: primary,
                            secondaryText: secondaryText,
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<DeadlineStatus>(
                              isExpanded: true,
                              isDense: true,
                              dropdownColor: surface,
                              iconEnabledColor: primary,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                              value: _status,
                              hint: Text(
                                'Tất cả',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: secondaryText,
                                ),
                              ),
                              items: [
                                DropdownMenuItem(
                                  child: Text(
                                    'Tất cả',
                                    style: TextStyle(color: textPrimary),
                                  ),
                                ),
                                for (final status in DeadlineStatus.values)
                                  DropdownMenuItem(
                                    value: status,
                                    child: Text(
                                      status.label,
                                      style: TextStyle(color: textPrimary),
                                    ),
                                  ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _status = value),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Deadlines List
                Expanded(child: _buildList(userId)),
              ],
            ),
    );
  }

  Widget _buildList(String userId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.primary;

    final provider = studyDeadlinesProvider(userId);
    Widget errorView() => EmptyStateView(
      icon: Icons.error_outline,
      title: 'Không thể tải danh sách deadline',
      subtitle: 'Vui lòng thử lại.',
      actionLabel: 'Thử lại',
      onAction: () => ref.invalidate(provider),
    );

    return ref
        .watch(provider)
        .when(
          loading: () => Center(
            child: CircularProgressIndicator(color: primary),
          ),
          error: (_, _) => errorView(),
          data: (result) => result.match(
            (_) => errorView(),
            (items) => _buildDeadlines(userId, items),
          ),
        );
  }

  Widget _buildDeadlines(String userId, List<StudyDeadline> deadlines) {
    final now = widget.clock();
    final visible = filterDeadlines(
      deadlines,
      now: now,
      week: _showAll ? null : _week,
      query: _query,
      status: _status,
    );
    if (visible.isEmpty) {
      final (title, subtitle) = switch ((
        deadlines.isEmpty,
        _query.trim().isNotEmpty || _status != null,
      )) {
        (true, _) => (
          'Chưa có deadline',
          'Tài khoản này chưa có bài tập trong danh sách.',
        ),
        (_, true) => (
          'Không tìm thấy deadline',
          'Hãy đổi từ khóa hoặc trạng thái.',
        ),
        _ => (
          'Tuần này không có deadline',
          'Chọn tuần khác hoặc xem tất cả deadline.',
        ),
      };
      return SingleChildScrollView(
        child: EmptyStateView(
          icon: Icons.assignment_outlined,
          title: title,
          subtitle: subtitle,
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          StudyDeadlineTile(userId: userId, deadline: visible[index], now: now),
    );
  }
}

class _DeadlineModeSegmentedBar extends StatelessWidget {
  final bool showAll;
  final Color trackColor;
  final Color activeColor;
  final Color borderColor;
  final Color activeText;
  final Color inactiveText;
  final bool isDark;
  final ValueChanged<bool> onSelect;

  const _DeadlineModeSegmentedBar({
    required this.showAll,
    required this.trackColor,
    required this.activeColor,
    required this.borderColor,
    required this.activeText,
    required this.inactiveText,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (false, 'Theo tuần'),
      (true, 'Tất cả deadline'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      child: Row(
        children: items.map((entry) {
          final active = showAll == entry.$1;
          return Expanded(
            child: Semantics(
              button: true,
              selected: active,
              label: entry.$2,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(entry.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? activeColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: active
                        ? [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: isDark ? 0.28 : 0.07),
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
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: active ? activeText : inactiveText,
                    ),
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