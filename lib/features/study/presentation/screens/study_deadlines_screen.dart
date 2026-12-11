import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
  Widget build(BuildContext context) {
    final userId = ref.watch(
      authControllerProvider.select((state) => state.user?.id),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Deadline & bài tập')),
      body: userId == null
          ? const Center(child: Text('Đăng nhập để xem deadline.'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Theo tuần')),
                          ButtonSegment(
                            value: true,
                            label: Text('Tất cả deadline'),
                          ),
                        ],
                        selected: {_showAll},
                        onSelectionChanged: (value) =>
                            setState(() => _showAll = value.single),
                      ),
                      if (!_showAll) ...[
                        const SizedBox(height: 12),
                        Text(
                          '${DateFormat('dd/MM/yyyy').format(_week.start)} – '
                          '${DateFormat('dd/MM/yyyy').format(_week.sunday)}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  setState(() => _week = _week.shift(-1)),
                              child: const Text('Tuần trước'),
                            ),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _week = _week.shift(1)),
                              child: const Text('Tuần sau'),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Tìm theo tên bài',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      const SizedBox(height: 8),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Trạng thái',
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<DeadlineStatus>(
                            isExpanded: true,
                            isDense: true,
                            value: _status,
                            hint: const Text('Tất cả'),
                            items: [
                              const DropdownMenuItem(child: Text('Tất cả')),
                              for (final status in DeadlineStatus.values)
                                DropdownMenuItem(
                                  value: status,
                                  child: Text(status.label),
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
                Expanded(child: _buildList(userId)),
              ],
            ),
    );
  }

  Widget _buildList(String userId) {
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
          loading: () => const Center(child: CircularProgressIndicator()),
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) =>
          StudyDeadlineTile(userId: userId, deadline: visible[index], now: now),
    );
  }
}
