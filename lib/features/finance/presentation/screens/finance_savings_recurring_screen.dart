import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';
import '../controllers/finance_controller.dart';
import '../widgets/finance_charts.dart';

/// Màn hình 06.11, 06.12, 06.16: Hũ mục tiêu tiết kiệm & Giao dịch định kỳ.
class FinanceSavingsRecurringScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const FinanceSavingsRecurringScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<FinanceSavingsRecurringScreen> createState() =>
      _FinanceSavingsRecurringScreenState();
}

class _FinanceSavingsRecurringScreenState
    extends ConsumerState<FinanceSavingsRecurringScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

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

  Future<void> _showCreateGoalSheet() async {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    var targetDate = DateTime.now().add(const Duration(days: 90));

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
                  'Tạo hũ mục tiêu tiết kiệm',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tên mục tiêu *',
                    hintText: 'Ví dụ: Mua iPad học tập / Quỹ TOEIC',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: targetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số tiền mục tiêu (VND) *',
                    suffixText: 'đ',
                  ),
                ),
                const SizedBox(height: 12),
                PaperCard(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: targetDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setModalState(() => targetDate = picked);
                    }
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.flag_outlined, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Text('Hạn hoàn thành:'),
                      const Spacer(),
                      Text(
                        '${targetDate.day.toString().padLeft(2, '0')}/${targetDate.month.toString().padLeft(2, '0')}/${targetDate.year}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final digits =
                        targetCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                    final amount = int.tryParse(digits) ?? 0;
                    final err = await ref
                        .read(financeControllerProvider.notifier)
                        .createSavingsGoal(
                          title: titleCtrl.text.trim(),
                          targetAmount: amount,
                          targetDate: targetDate,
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
                  child: const Text('Tạo hũ tiết kiệm'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    targetCtrl.dispose();
  }

  Future<void> _showContributeDialog(SavingsGoal goal) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Nạp tiền: ${goal.title}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Số tiền nạp thêm (VND)',
            suffixText: 'đ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              final digits = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              final add = int.tryParse(digits) ?? 0;
              final err = await ref
                  .read(financeControllerProvider.notifier)
                  .contributeSavingsGoal(goalId: goal.id, addAmount: add);
              if (!ctx.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(err)),
                );
                return;
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Nạp vào hũ'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _showCreateRecurringSheet() async {
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    var type = TransactionType.expense;
    var category = FinanceCategories.expense.first;
    var frequency = 'monthly';
    var nextDue = DateTime.now().add(const Duration(days: 7));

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
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Thêm giao dịch định kỳ',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<TransactionType>(
                    segments: const [
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: Text('Chi định kỳ'),
                      ),
                      ButtonSegment(
                        value: TransactionType.income,
                        label: Text('Thu định kỳ'),
                      ),
                    ],
                    selected: {type},
                    onSelectionChanged: (s) {
                      setModalState(() {
                        type = s.first;
                        category = type == TransactionType.expense
                            ? FinanceCategories.expense.first
                            : FinanceCategories.income.first;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên khoản định kỳ *',
                      hintText: 'Ví dụ: Tiền trọ / Học phí / 4G',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Số tiền (VND) *',
                      suffixText: 'đ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Danh mục'),
                    items: (type == TransactionType.expense
                            ? FinanceCategories.expense
                            : FinanceCategories.income)
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'weekly', label: Text('Hằng tuần')),
                      ButtonSegment(value: 'monthly', label: Text('Hằng tháng')),
                    ],
                    selected: {frequency},
                    onSelectionChanged: (s) =>
                        setModalState(() => frequency = s.first),
                  ),
                  const SizedBox(height: 12),
                  PaperCard(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: nextDue,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setModalState(() => nextDue = picked);
                      }
                    },
                    child: Row(
                      children: [
                        const Icon(Icons.event_repeat_outlined,
                            color: AppColors.primary),
                        const SizedBox(width: 8),
                        const Text('Ngày đến hạn kế tiếp:'),
                        const Spacer(),
                        Text(
                          '${nextDue.day.toString().padLeft(2, '0')}/${nextDue.month.toString().padLeft(2, '0')}/${nextDue.year}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () async {
                      final digits =
                          amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                      final amount = int.tryParse(digits) ?? 0;
                      final err = await ref
                          .read(financeControllerProvider.notifier)
                          .createRecurring(
                            title: titleCtrl.text.trim(),
                            type: type,
                            amount: amount,
                            category: category,
                            frequency: frequency,
                            dayOfPeriod: nextDue.day,
                            nextDueDate: nextDue,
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
                    child: const Text('Lưu lịch định kỳ'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    amountCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final data = ref.watch(financeControllerProvider).dashboard;
    final goals = data.savingsGoals;
    final recurring = data.recurringTransactions;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tiết kiệm & Định kỳ'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Hũ tiết kiệm'),
            Tab(text: 'Giao dịch định kỳ'),
          ],
        ),
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _tabController,
        builder: (_, _) => FloatingActionButton.extended(
          backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
          foregroundColor: isDark ? AppColors.darkBgMain : Colors.white,
          onPressed: _tabController.index == 0
              ? _showCreateGoalSheet
              : _showCreateRecurringSheet,
          icon: const Icon(Icons.add),
          label: Text(_tabController.index == 0 ? 'Tạo hũ mới' : 'Thêm định kỳ'),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Hũ tiết kiệm
          goals.isEmpty
              ? EmptyStateView(
                  icon: Icons.savings_outlined,
                  title: 'Chưa có hũ mục tiêu tiết kiệm',
                  subtitle:
                      'Đặt mục tiêu mua thiết bị học tập hoặc quỹ dự phòng để CapGo tính mức góp mỗi tháng.',
                  actionLabel: 'Tạo hũ tiết kiệm',
                  onAction: _showCreateGoalSheet,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: goals.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final g = goals[i];
                    return PaperCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.savings_outlined,
                                  color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  g.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => ref
                                    .read(financeControllerProvider.notifier)
                                    .deleteSavingsGoal(g.id),
                                icon: const Icon(Icons.delete_outline, size: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: g.progress,
                              minHeight: 9,
                              backgroundColor: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.bgSoft,
                              valueColor:
                                  const AlwaysStoppedAnimation(AppColors.success),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${FinanceCalculator.formatVnd(g.currentAmount)} / ${FinanceCalculator.formatVnd(g.targetAmount)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${(g.progress * 100).toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Gợi ý góp: ${FinanceCalculator.formatVnd(g.monthlySuggestion)}/tháng · Hạn ${g.targetDate.day.toString().padLeft(2, '0')}/${g.targetDate.month.toString().padLeft(2, '0')}/${g.targetDate.year}',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () => _showContributeDialog(g),
                            icon: const Icon(Icons.add_circle_outline, size: 18),
                            label: const Text('Nạp tiền vào hũ'),
                          ),
                        ],
                      ),
                    );
                  },
                ),

          // Tab 2: Giao dịch định kỳ
          recurring.isEmpty
              ? EmptyStateView(
                  icon: Icons.event_repeat_outlined,
                  title: 'Chưa có giao dịch định kỳ',
                  subtitle:
                      'Theo dõi tiền trọ, gói 4G, học bổng lặp hằng tuần hoặc hằng tháng.',
                  actionLabel: 'Thêm lịch định kỳ',
                  onAction: _showCreateRecurringSheet,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: recurring.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final r = recurring[i];
                    final isIncome = r.type == TransactionType.income;
                    return PaperCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: isDark
                                    ? AppColors.darkSurfaceElevated
                                    : AppColors.bgWarm,
                                child: Icon(
                                  FinanceCategoryStyle.iconFor(r.category),
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      '${r.frequency == 'weekly' ? 'Hằng tuần' : 'Hằng tháng'} · Đến hạn ${r.nextDueDate.day.toString().padLeft(2, '0')}/${r.nextDueDate.month.toString().padLeft(2, '0')}/${r.nextDueDate.year}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: r.isActive,
                                onChanged: (v) => ref
                                    .read(financeControllerProvider.notifier)
                                    .toggleRecurringActive(
                                      recurringId: r.id,
                                      isActive: v,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${isIncome ? '+' : '−'}${FinanceCalculator.formatVnd(r.amount)}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: isIncome
                                      ? AppColors.success
                                      : AppColors.danger,
                                ),
                              ),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: () async {
                                      final err = await ref
                                          .read(
                                              financeControllerProvider.notifier)
                                          .recordRecurringOccurrence(r.id);
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            err ??
                                                'Đã ghi giao dịch kỳ này & cập nhật hạn mới!',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.check_circle_outline,
                                        size: 18),
                                    label: const Text('Ghi kỳ này'),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => ref
                                        .read(
                                            financeControllerProvider.notifier)
                                        .deleteRecurring(r.id),
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
