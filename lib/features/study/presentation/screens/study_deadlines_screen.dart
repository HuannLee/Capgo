import '../widgets/assignment_ui.dart';
import 'assignment_editor.dart';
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
  String? _course;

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

  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider.select((s) => s.user?.id), (
      previous,
      next,
    ) {
      if (previous != next) {
        _searchCtrl.clear();
        setState(() {
          _course = null;
          _status = null;
          _query = '';
        });
      }
    });
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );
    return Scaffold(
      backgroundColor: context.page,
      appBar: context.studyBar(
        'Deadline & bài tập',
        actions: [
          if (userId != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: context.coffee,
                  foregroundColor: context.night
                      ? context.scheme.onPrimary
                      : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                tooltip: 'Tạo bài tập cá nhân',
                onPressed: () => editAssignment(context, userId),
                icon: const Icon(Icons.add),
              ),
            ),
        ],
      ),
      body: userId == null
          ? const Center(child: Text('Đăng nhập để xem deadline.'))
          : SafeArea(child: _buildList(userId)),
    );
  }

  Future<void> filters(Map<String, String> names) async {
    FocusScope.of(context).unfocus();
    var course = names.containsKey(_course) ? _course : null;
    var status = _status;
    final owner = ref.read(authControllerProvider).user?.id;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheet) => StatefulBuilder(
        builder: (ctx, update) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Lọc bài tập', style: heading),
                sectionTitle('Môn học'),
                DropdownButton<String>(
                  isExpanded: true,
                  value: course ?? '',
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Tất cả môn học'),
                    ),
                    for (final e in names.entries)
                      DropdownMenuItem(
                        value: e.key,
                        child: Text(e.value, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => update(() => course = v == '' ? null : v),
                ),
                sectionTitle('Trạng thái'),
                DropdownButton<DeadlineStatus>(
                  isExpanded: true,
                  value: status,
                  hint: const Text('Tất cả'),
                  items: [
                    const DropdownMenuItem(child: Text('Tất cả')),
                    for (final v in DeadlineStatus.values)
                      DropdownMenuItem(value: v, child: Text(v.label)),
                  ],
                  onChanged: (v) => update(() => status = v),
                ),
                TextButton(
                  onPressed: () => update(() {
                    course = null;
                    status = null;
                  }),
                  child: const Text('Đặt lại'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Áp dụng'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted &&
        ok == true &&
        owner == ref.read(authControllerProvider).user?.id) {
      setState(() {
        _course = course;
        _status = status;
      });
    }
  }

  Widget weekPanel(List<StudyDeadline> items, DateTime now) {
    final start = _week.start;
    final end = _week.sunday;
    final tasks = items.where((d) => _week.contains(d.dueAt));
    final done = tasks
        .where((d) => d.status == DeadlineStatus.submitted)
        .length;
    final days = tasks.map((d) => d.dueAt.toLocal().weekday).toSet();
    final fmt = DateFormat(
      start.year == now.year && end.year == now.year ? 'dd/MM' : 'dd/MM/yyyy',
    );
    Widget day(int i) {
      final date = DateTime(start.year, start.month, start.day + i);
      final today = DateUtils.isSameDay(date, now);
      final color = today
          ? (context.night ? context.scheme.onPrimary : Colors.white)
          : null;
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 1),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: today ? context.coffee : null,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            children: [
              FittedBox(
                child: Text(
                  i == 6 ? 'CN' : 'T${i + 2}',
                  style: TextStyle(fontSize: 11, color: color ?? context.muted),
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    fontSize: 15,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              CircleAvatar(
                radius: 2.5,
                backgroundColor: days.contains(i + 1)
                    ? color ?? context.coffee
                    : Colors.transparent,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cream,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tuần ${start.month == end.month ? start.day : fmt.format(start)} – ${fmt.format(end)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${tasks.length - done} bài cần làm · $done bài đã hoàn thành',
                      style: TextStyle(fontSize: 12, color: context.muted),
                    ),
                  ],
                ),
              ),
              for (final step in [-1, 1])
                IconButton(
                  tooltip: step < 0 ? 'Tuần trước' : 'Tuần sau',
                  color: context.coffee,
                  onPressed: () => setState(() => _week = _week.shift(step)),
                  icon: Icon(
                    step < 0 ? Icons.arrow_back : Icons.chevron_right,
                    size: 20,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(children: List.generate(7, day)),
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
          loading: () =>
              Center(child: CircularProgressIndicator(color: primary)),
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
      courseId: _course,
      status: _status,
    );
    final names = {
      for (final d in deadlines)
        if (d.courseId != null) d.courseId!: d.courseName,
    };
    final groups = <String, List<StudyDeadline>>{
      for (final key in ['Quá hạn', 'Hôm nay', 'Sắp tới', 'Đã hoàn thành'])
        key: [],
    };
    for (final d in visible) {
      final group = switch (d.statusAt(now)) {
        DeadlineStatus.submitted => 'Đã hoàn thành',
        DeadlineStatus.overdue => 'Quá hạn',
        _ =>
          DateUtils.isSameDay(d.dueAt.toLocal(), now) ? 'Hôm nay' : 'Sắp tới',
      };
      groups[group]!.add(d);
    }
    final children = <Widget>[
      _DeadlineModeSegmentedBar(
        showAll: _showAll,
        trackColor: context.track,
        activeColor: context.scheme.surface,
        borderColor: context.track,
        activeText: context.coffee,
        inactiveText: context.muted,
        isDark: context.night,
        onSelect: (v) => setState(() => _showAll = v),
      ),
      if (!_showAll) weekPanel(deadlines, now),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (q) => setState(() => _query = q),
              decoration: InputDecoration(
                hintText: 'Tìm bài tập hoặc môn học',
                hintStyle: TextStyle(fontSize: 13, color: context.muted),
                filled: true,
                fillColor: context.scheme.surface,
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: context.track),
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Xóa tìm kiếm',
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          IconButton.outlined(
            style: IconButton.styleFrom(
              backgroundColor: context.scheme.surface,
              side: BorderSide(color: context.track),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              minimumSize: const Size.square(46),
            ),
            tooltip: 'Lọc bài tập',
            onPressed: () => filters(names),
            icon: Badge(
              isLabelVisible: _course != null || _status != null,
              child: Icon(Icons.tune, color: context.coffee, size: 20),
            ),
          ),
        ],
      ),
    ];
    if (visible.isEmpty) {
      final (title, subtitle) = switch ((
        deadlines.isEmpty,
        _course != null || _query.trim().isNotEmpty || _status != null,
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
      children.add(
        EmptyStateView(
          icon: Icons.assignment_outlined,
          title: title,
          subtitle: subtitle,
        ),
      );
    }
    for (final e in groups.entries) {
      if (e.value.isEmpty) continue;
      if (e.key == 'Đã hoàn thành') {
        final open = expanded || _status == DeadlineStatus.submitted;
        children.add(
          TextButton(
            onPressed: _status == DeadlineStatus.submitted
                ? null
                : () => setState(() => expanded = !expanded),
            child: Row(
              children: [
                Expanded(child: Text('Đã hoàn thành (${e.value.length})')),
                Icon(open ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        );
        if (!open) continue;
      } else {
        children.add(sectionTitle(e.key));
      }
      for (final d in e.value) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: StudyDeadlineTile(userId: userId, deadline: d, now: now),
          ),
        );
      }
    }
    return ListView(padding: const EdgeInsets.all(16), children: children);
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
    const items = [(false, 'Theo tuần'), (true, 'Tất cả')];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(12),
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
                    borderRadius: BorderRadius.circular(12),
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
