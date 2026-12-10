import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';
import '../controllers/finance_controller.dart';
import '../widgets/finance_charts.dart';

/// Màn hình 06.08 - 06.10: Ngân sách danh mục + Báo cáo Tuần / Tháng / Học kỳ.
class FinanceBudgetReportScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const FinanceBudgetReportScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<FinanceBudgetReportScreen> createState() =>
      _FinanceBudgetReportScreenState();
}

class _FinanceBudgetReportScreenState
    extends ConsumerState<FinanceBudgetReportScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  FinanceReportPeriod _reportPeriod = FinanceReportPeriod.month;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showUpsertBudgetSheet({CategoryBudget? existing}) async {
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.limitAmount.toString() : '',
    );
    var selectedCategory = existing?.category ?? FinanceCategories.expense.first;
    var threshold = existing?.alertThresholdPercent ?? 80;
    var alertEnabled = existing?.alertEnabled ?? true;
    final monthKey = ref.read(financeControllerProvider).selectedMonthKey;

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
                Text(
                  existing == null
                      ? 'Thiết lập hạn mức ($monthKey)'
                      : 'Cập nhật hạn mức ($monthKey)',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Danh mục chi'),
                  items: FinanceCategories.expense
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: existing != null
                      ? null
                      : (v) {
                          if (v != null) {
                            setModalState(() => selectedCategory = v);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Hạn mức tháng (VND) *',
                    hintText: 'Ví dụ: 1500000',
                    suffixText: 'đ',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Cảnh báo khi dùng đạt $threshold%'),
                  value: alertEnabled,
                  onChanged: (v) => setModalState(() => alertEnabled = v),
                ),
                if (alertEnabled)
                  Slider(
                    value: threshold.toDouble(),
                    min: 50,
                    max: 95,
                    divisions: 9,
                    label: '$threshold%',
                    onChanged: (v) =>
                        setModalState(() => threshold = v.round()),
                  ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    final digits =
                        amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                    final limit = int.tryParse(digits) ?? 0;
                    final err = await ref
                        .read(financeControllerProvider.notifier)
                        .upsertBudget(
                          category: selectedCategory,
                          monthKey: monthKey,
                          limitAmount: limit,
                          alertEnabled: alertEnabled,
                          alertThresholdPercent: threshold,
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
                  child: const Text('Lưu ngân sách'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    amountCtrl.dispose();
  }

  void _shiftMonth(int delta) {
    final current = ref.read(financeControllerProvider).selectedMonthKey;
    final parts = current.split('-');
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    final next = DateTime(year, month + delta, 1);
    ref
        .read(financeControllerProvider.notifier)
        .setSelectedMonthKey(FinanceCalculator.monthKeyFor(next));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(financeControllerProvider);
    final statuses = state.budgetStatuses;
    final report = FinanceCalculator.computeReport(
      state.dashboard.transactions,
      period: _reportPeriod,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ngân sách & Báo cáo'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Ngân sách'),
            Tab(text: 'Báo cáo xu hướng'),
          ],
        ),
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _tabController,
        builder: (_, _) => _tabController.index == 0
            ? FloatingActionButton.extended(
                backgroundColor:
                    isDark ? AppColors.darkPrimary : AppColors.primary,
                foregroundColor: isDark ? AppColors.darkBgMain : Colors.white,
                onPressed: () => _showUpsertBudgetSheet(),
                icon: const Icon(Icons.add),
                label: const Text('Đặt hạn mức'),
              )
            : const SizedBox.shrink(),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Ngân sách
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            children: [
              PaperCard(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => _shiftMonth(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      'Tháng ${state.selectedMonthKey}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shiftMonth(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (statuses.isEmpty)
                PaperCard(
                  child: EmptyStateView(
                    icon: Icons.speed_outlined,
                    title: 'Chưa có hạn mức cho ${state.selectedMonthKey}',
                    subtitle:
                        'Đặt hạn mức từng danh mục để nhận cảnh báo khi chi đạt 80% hoặc vượt ngân sách.',
                    actionLabel: 'Tạo hạn mức đầu tiên',
                    onAction: () => _showUpsertBudgetSheet(),
                  ),
                )
              else
                for (final item in statuses) ...[
                  _BudgetCard(
                    status: item,
                    isDark: isDark,
                    onEdit: () => _showUpsertBudgetSheet(existing: item.budget),
                    onDelete: () => ref
                        .read(financeControllerProvider.notifier)
                        .deleteBudget(item.budget.id),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),

          // Tab 2: Báo cáo phân tích
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<FinanceReportPeriod>(
                segments: const [
                  ButtonSegment(
                    value: FinanceReportPeriod.week,
                    label: Text('Tuần'),
                  ),
                  ButtonSegment(
                    value: FinanceReportPeriod.month,
                    label: Text('Tháng'),
                  ),
                  ButtonSegment(
                    value: FinanceReportPeriod.semester,
                    label: Text('Học kỳ'),
                  ),
                ],
                selected: {_reportPeriod},
                onSelectionChanged: (sel) =>
                    setState(() => _reportPeriod = sel.first),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: PaperCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tổng thu kỳ này',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '+${FinanceCalculator.formatVnd(report.totalIncome)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PaperCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tổng chi kỳ này',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '−${FinanceCalculator.formatVnd(report.totalExpense)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.danger,
                            ),
                          ),
                          if (report.expenseDeltaPercent != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              '${report.expenseDeltaPercent! >= 0 ? '+' : ''}${report.expenseDeltaPercent!.toStringAsFixed(1)}% so với kỳ trước',
                              style: TextStyle(
                                fontSize: 11,
                                color: report.expenseDeltaPercent! > 0
                                    ? AppColors.danger
                                    : AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Biểu đồ xu hướng Thu & Chi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FinanceTrendBarChart(buckets: report.buckets),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tỷ trọng chi tiêu theo danh mục',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ExpenseDonutChart(
                      items: report.categoryBreakdown,
                      totalExpense: report.totalExpense,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final BudgetStatus status;
  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BudgetCard({
    required this.status,
    required this.isDark,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final b = status.budget;
    final ratio = (status.spentPercent / 100.0).clamp(0.0, 1.0);
    final Color barColor;
    final String badgeText;
    final Color badgeBg;
    if (status.isOverLimit) {
      barColor = AppColors.danger;
      badgeText = 'Vượt mức (${status.spentPercent.toStringAsFixed(0)}%)';
      badgeBg = AppColors.danger.withValues(alpha: 0.16);
    } else if (status.isNearLimit) {
      barColor = AppColors.primary;
      badgeText = 'Gần chạm ngưỡng (${status.spentPercent.toStringAsFixed(0)}%)';
      badgeBg = isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm;
    } else {
      barColor = AppColors.success;
      badgeText = 'An toàn (${status.spentPercent.toStringAsFixed(0)}%)';
      badgeBg = AppColors.successSurface;
    }

    return PaperCard(
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                FinanceCategoryStyle.iconFor(b.category),
                color: barColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  b.category,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: status.isOverLimit
                        ? AppColors.danger
                        : (status.isNearLimit
                            ? AppColors.primary
                            : AppColors.success),
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 9,
              backgroundColor:
                  isDark ? AppColors.darkSurfaceElevated : AppColors.bgSoft,
              valueColor: AlwaysStoppedAnimation(barColor),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Đã chi: ${FinanceCalculator.formatVnd(status.spentAmount)}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Text(
                'Hạn mức: ${FinanceCalculator.formatVnd(b.limitAmount)}',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
