import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';
import '../controllers/finance_controller.dart';
import '../widgets/finance_charts.dart';

/// Màn hình 06.07 - Lịch sử giao dịch (tìm kiếm + lọc Thu/Chi + lọc danh mục).
class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends ConsumerState<TransactionHistoryScreen> {
  final _searchCtrl = TextEditingController();
  String _typeFilter = 'all'; // all | income | expense
  String _categoryFilter = 'Tất cả';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final allTxs = ref.watch(financeControllerProvider).dashboard.transactions;
    final query = _searchCtrl.text.trim().toLowerCase();

    final filtered = allTxs.where((tx) {
      if (_typeFilter == 'income' && tx.type != TransactionType.income) {
        return false;
      }
      if (_typeFilter == 'expense' && tx.type != TransactionType.expense) {
        return false;
      }
      if (_categoryFilter != 'Tất cả' && tx.category != _categoryFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay =
            '${tx.merchantName} ${tx.note} ${tx.category} ${tx.amount}'.toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList();

    final categories = ['Tất cả', ...FinanceCategories.all];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch sử giao dịch'),
        actions: [
          IconButton(
            tooltip: 'Thêm giao dịch',
            onPressed: () => context.push('/finance/add'),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Tìm theo ghi chú, cửa hàng, số tiền...',
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'all', label: Text('Tất cả')),
                ButtonSegment(value: 'expense', label: Text('Chi tiêu')),
                ButtonSegment(value: 'income', label: Text('Thu nhập')),
              ],
              selected: {_typeFilter},
              onSelectionChanged: (s) => setState(() => _typeFilter = s.first),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final cat = categories[i];
                final selected = _categoryFilter == cat;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => setState(() => _categoryFilter = cat),
                );
              },
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    title: 'Không có giao dịch phù hợp',
                    subtitle:
                        'Thử đổi bộ lọc hoặc bấm nút bên dưới để thêm giao dịch mới.',
                    actionLabel: 'Thêm giao dịch',
                    onAction: () => context.push('/finance/add'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final tx = filtered[i];
                      final isIncome = tx.type == TransactionType.income;
                      return PaperCard(
                        onTap: () => context.push('/finance/edit/${tx.id}'),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.bgWarm,
                              child: Icon(
                                FinanceCategoryStyle.iconFor(tx.category),
                                color: isDark
                                    ? AppColors.darkPrimary
                                    : AppColors.primary,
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
                                        : (tx.note.isNotEmpty
                                            ? tx.note
                                            : tx.category),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      tx.category,
                                      if (tx.note.isNotEmpty) tx.note,
                                      if (tx.ocrLatencyMs != null)
                                        'OCR ${tx.ocrLatencyMs}ms',
                                      if (tx.receiptImageUrl != null) 'Có ảnh',
                                    ].join(' · '),
                                    maxLines: 2,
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
                                  '${isIncome ? '+' : '−'}${FinanceCalculator.formatVnd(tx.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: isIncome
                                        ? AppColors.success
                                        : AppColors.danger,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${tx.transactionDate.day.toString().padLeft(2, '0')}/${tx.transactionDate.month.toString().padLeft(2, '0')}/${tx.transactionDate.year}',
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
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
