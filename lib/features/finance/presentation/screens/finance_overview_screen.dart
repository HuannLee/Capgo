import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';
import '../controllers/finance_controller.dart';
import '../widgets/finance_charts.dart';

/// Màn hình 06.01 / 06.02 / 06.02a - Tổng quan tài chính sinh viên.
class FinanceOverviewScreen extends ConsumerWidget {
  const FinanceOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(financeControllerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = state.summary;
    final txs = state.dashboard.transactions;
    final alerts = state.alertBudgets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài chính sinh viên'),
        actions: [
          IconButton(
            tooltip: 'Quét hóa đơn OCR',
            onPressed: () => context.push('/finance/add?ocr=1'),
            icon: const Icon(Icons.document_scanner_outlined),
          ),
          IconButton(
            tooltip: 'Lịch sử giao dịch',
            onPressed: () => context.push('/finance/history'),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
        foregroundColor: isDark ? AppColors.darkBgMain : Colors.white,
        onPressed: () => context.push('/finance/add'),
        icon: const Icon(Icons.add),
        label: const Text(
          'Giao dịch',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(financeControllerProvider.notifier).loadDashboard(),
        child: state.isLoading && txs.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  LoadingSkeleton(height: 120),
                  SizedBox(height: 16),
                  LoadingSkeleton(height: 96),
                  SizedBox(height: 16),
                  LoadingSkeleton(height: 220),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                children: [
                  _BalanceHeroCard(summary: summary, isDark: isDark),
                  const SizedBox(height: 14),
                  _QuickActionGrid(
                    isDark: isDark,
                    onScanOcr: () => context.push('/finance/add?ocr=1'),
                    onAddTx: () => context.push('/finance/add'),
                    onBudgets: () => context.push('/finance/budget-report?tab=0'),
                    onReports: () => context.push('/finance/budget-report?tab=1'),
                    onSavings: () => context.push('/finance/savings?tab=0'),
                    onGroup: () => context.push('/finance/group?tab=0'),
                  ),
                  if (alerts.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _BudgetAlertsBanner(
                      alerts: alerts,
                      isDark: isDark,
                      onTap: () => context.push('/finance/budget-report?tab=0'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  PaperCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Chi tiêu tháng ${state.selectedMonthKey}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  context.push('/finance/budget-report?tab=1'),
                              child: const Text('Báo cáo'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ExpenseDonutChart(
                          items: state.expenseBreakdown,
                          totalExpense: state.expenseBreakdown.fold<int>(
                            0,
                            (sum, item) => sum + item.amount,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Giao dịch gần đây',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/finance/history'),
                        child: Text('Xem tất cả (${txs.length})'),
                      ),
                    ],
                  ),
                  if (txs.isEmpty)
                    PaperCard(
                      child: EmptyStateView(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Chưa có giao dịch nào',
                        subtitle:
                            'Ghi chép thu chi hằng ngày hoặc quét hóa đơn OCR để CapGo tự tách số tiền VND.',
                        actionLabel: 'Thêm giao dịch đầu tiên',
                        onAction: () => context.push('/finance/add'),
                      ),
                    )
                  else
                    for (final tx in txs.take(5)) ...[
                      _TransactionTile(
                        tx: tx,
                        isDark: isDark,
                        onTap: () => context.push('/finance/edit/${tx.id}'),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
      ),
    );
  }
}

class _BalanceHeroCard extends StatelessWidget {
  final FinanceSummary summary;
  final bool isDark;

  const _BalanceHeroCard({required this.summary, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? AppColors.darkPrimary : AppColors.primary;
    final labelColor = isDark ? AppColors.darkBgMain : AppColors.bgWarm;
    final valueColor = isDark ? AppColors.darkBgMain : Colors.white;

    return PaperCard(
      backgroundColor: bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SỐ DƯ HIỆN TẠI',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: labelColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: valueColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Offline-First LWW',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            FinanceCalculator.formatVnd(summary.balance),
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tổng thu',
                      style: TextStyle(fontSize: 11, color: labelColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '+${FinanceCalculator.formatVnd(summary.totalIncome)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: valueColor,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Tổng chi',
                      style: TextStyle(fontSize: 11, color: labelColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '−${FinanceCalculator.formatVnd(summary.totalExpense)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: valueColor,
                      ),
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

class _QuickActionGrid extends StatelessWidget {
  final bool isDark;
  final VoidCallback onScanOcr;
  final VoidCallback onAddTx;
  final VoidCallback onBudgets;
  final VoidCallback onReports;
  final VoidCallback onSavings;
  final VoidCallback onGroup;

  const _QuickActionGrid({
    required this.isDark,
    required this.onScanOcr,
    required this.onAddTx,
    required this.onBudgets,
    required this.onReports,
    required this.onSavings,
    required this.onGroup,
  });

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        icon: Icons.document_scanner_outlined,
        label: 'Quét OCR',
        highlight: true,
        onTap: onScanOcr,
      ),
      (
        icon: Icons.add_circle_outline,
        label: 'Ghi thu/chi',
        highlight: false,
        onTap: onAddTx,
      ),
      (
        icon: Icons.speed_outlined,
        label: 'Ngân sách',
        highlight: false,
        onTap: onBudgets,
      ),
      (
        icon: Icons.bar_chart_rounded,
        label: 'Báo cáo',
        highlight: false,
        onTap: onReports,
      ),
      (
        icon: Icons.savings_outlined,
        label: 'Tiết kiệm',
        highlight: false,
        onTap: onSavings,
      ),
      (
        icon: Icons.groups_outlined,
        label: 'Quỹ nhóm',
        highlight: false,
        onTap: onGroup,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: actions.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.32,
      ),
      itemBuilder: (_, i) {
        final item = actions[i];
        return PaperCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          backgroundColor: item.highlight
              ? (isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm)
              : null,
          onTap: item.onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                item.icon,
                color: isDark ? AppColors.darkPrimary : AppColors.primary,
                size: 22,
              ),
              const SizedBox(height: 6),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BudgetAlertsBanner extends StatelessWidget {
  final List<BudgetStatus> alerts;
  final bool isDark;
  final VoidCallback onTap;

  const _BudgetAlertsBanner({
    required this.alerts,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasOver = alerts.any((b) => b.isOverLimit);
    final top = alerts.first;
    final bg = hasOver
        ? AppColors.danger.withValues(alpha: isDark ? 0.22 : 0.14)
        : (isDark ? AppColors.darkSurfaceElevated : AppColors.creamHighlight);

    return PaperCard(
      backgroundColor: bg,
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            hasOver ? Icons.warning_amber_rounded : Icons.notifications_active_outlined,
            color: hasOver ? AppColors.danger : AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasOver
                      ? 'Vượt hạn mức ${top.budget.category} (${top.spentPercent.toStringAsFixed(0)}%)'
                      : 'Sắp chạm ngưỡng ${top.budget.category} (${top.spentPercent.toStringAsFixed(0)}%)',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${alerts.length} danh mục cần chú ý trong tháng này · Bấm để xem',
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
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final FinanceTransaction tx;
  final bool isDark;
  final VoidCallback onTap;

  const _TransactionTile({
    required this.tx,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = tx.type == TransactionType.income;
    final amountPrefix = isIncome ? '+' : '−';
    final amountColor = isIncome ? AppColors.success : AppColors.danger;
    final subtitleParts = <String>[
      tx.category,
      if (tx.note.isNotEmpty) tx.note,
      if (tx.ocrLatencyMs != null) 'OCR ${tx.ocrLatencyMs}ms',
    ];

    return PaperCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor:
                isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
            child: Icon(
              FinanceCategoryStyle.iconFor(tx.category),
              color: isDark ? AppColors.darkPrimary : AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.merchantName.isNotEmpty
                      ? tx.merchantName
                      : (tx.note.isNotEmpty ? tx.note : tx.category),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$amountPrefix${FinanceCalculator.formatVnd(tx.amount)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${tx.transactionDate.day.toString().padLeft(2, '0')}/${tx.transactionDate.month.toString().padLeft(2, '0')}',
                style: TextStyle(
                  fontSize: 11,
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
