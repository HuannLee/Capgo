import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/finance_entities.dart';

abstract final class FinanceCalculator {
  /// Định dạng tiền VND kiểu `1.500.000 đ`.
  static String formatVnd(int amount) {
    final isNegative = amount < 0;
    final absDigits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < absDigits.length; i++) {
      final remaining = absDigits.length - i;
      buffer.write(absDigits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    final prefix = isNegative ? '-' : '';
    return '$prefix$buffer đ';
  }

  /// Trả về khóa tháng dạng `YYYY-MM`.
  static String monthKeyFor(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    return '${date.year}-$month';
  }

  static String dateIsoFor(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  static FinanceSummary computeSummary(List<FinanceTransaction> txs) {
    var income = 0;
    var expense = 0;
    for (final tx in txs) {
      if (tx.type == TransactionType.income) {
        income += tx.amount;
      } else {
        expense += tx.amount;
      }
    }
    return FinanceSummary(
      balance: income - expense,
      totalIncome: income,
      totalExpense: expense,
    );
  }

  static List<CategoryBreakdownItem> computeExpenseBreakdown(
    List<FinanceTransaction> txs, {
    String? monthKey,
  }) {
    final byCategory = <String, int>{};
    var total = 0;
    for (final tx in txs) {
      if (tx.type != TransactionType.expense) continue;
      if (monthKey != null && monthKeyFor(tx.transactionDate) != monthKey) {
        continue;
      }
      byCategory[tx.category] = (byCategory[tx.category] ?? 0) + tx.amount;
      total += tx.amount;
    }
    if (total == 0) return const [];

    final items = byCategory.entries
        .map(
          (entry) => CategoryBreakdownItem(
            category: entry.key,
            amount: entry.value,
            ratio: entry.value / total,
          ),
        )
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return items;
  }

  static List<BudgetStatus> evaluateBudgets(
    List<CategoryBudget> budgets,
    List<FinanceTransaction> txs, {
    required String monthKey,
  }) {
    final spentByCat = <String, int>{};
    for (final tx in txs) {
      if (tx.type != TransactionType.expense) continue;
      if (monthKeyFor(tx.transactionDate) != monthKey) continue;
      spentByCat[tx.category] = (spentByCat[tx.category] ?? 0) + tx.amount;
    }

    final statuses = <BudgetStatus>[];
    for (final budget in budgets) {
      if (budget.monthKey != monthKey) continue;
      final spent = spentByCat[budget.category] ?? 0;
      final pct =
          budget.limitAmount <= 0 ? 0.0 : (spent / budget.limitAmount) * 100.0;
      final isOver = spent > budget.limitAmount;
      final isNear =
          budget.alertEnabled && !isOver && pct >= budget.alertThresholdPercent;

      statuses.add(
        BudgetStatus(
          budget: budget,
          spentAmount: spent,
          spentPercent: pct,
          isNearLimit: isNear,
          isOverLimit: isOver,
        ),
      );
    }

    statuses.sort((a, b) => b.spentPercent.compareTo(a.spentPercent));
    return statuses;
  }

  static int computeMonthlySavingsSuggestion({
    required int targetAmount,
    required int currentAmount,
    required DateTime targetDate,
    DateTime? now,
  }) {
    final remaining = targetAmount - currentAmount;
    if (remaining <= 0) return 0;

    final ref = now ?? DateTime.now();
    final yearDiff = targetDate.year - ref.year;
    final monthDiff = targetDate.month - ref.month;
    var months = yearDiff * 12 + monthDiff;
    if (targetDate.day > ref.day) {
      months += 1;
    }
    if (months < 1) months = 1;

    return (remaining / months).ceil();
  }

  static Either<Failure, List<BillSplitParticipant>> computeBillSplit({
    required int totalAmount,
    required String mode,
    required List<String> names,
    List<int>? customAmounts,
    List<double>? customPercents,
  }) {
    if (totalAmount <= 0) {
      return left(
        const ValidationFailure('Tổng hóa đơn phải lớn hơn 0 đ.'),
      );
    }

    final cleaned =
        names.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (cleaned.isEmpty) {
      return left(
        const ValidationFailure('Cần ít nhất 1 người để chia hóa đơn.'),
      );
    }

    if (mode == 'equal') {
      final count = cleaned.length;
      final base = totalAmount ~/ count;
      var remainder = totalAmount % count;
      final result = <BillSplitParticipant>[];
      for (var i = 0; i < count; i++) {
        final share = base + (remainder > 0 ? 1 : 0);
        if (remainder > 0) remainder--;
        final pct = (share / totalAmount) * 100.0;
        result.add(
          BillSplitParticipant(
            name: cleaned[i],
            amount: share,
            percent: double.parse(pct.toStringAsFixed(1)),
            isPaid: i == 0,
          ),
        );
      }
      return right(result);
    }

    if (mode == 'amount') {
      if (customAmounts == null || customAmounts.length != cleaned.length) {
        return left(
          const ValidationFailure(
            'Số lượng khoản tiền không khớp với số thành viên.',
          ),
        );
      }
      var sum = 0;
      for (final a in customAmounts) {
        if (a < 0) {
          return left(
            const ValidationFailure('Số tiền từng người không thể âm.'),
          );
        }
        sum += a;
      }
      if (sum != totalAmount) {
        return left(
          ValidationFailure(
            'Tổng số tiền đã chia (${formatVnd(sum)}) phải bằng ${formatVnd(totalAmount)}.',
          ),
        );
      }
      final result = <BillSplitParticipant>[];
      for (var i = 0; i < cleaned.length; i++) {
        final share = customAmounts[i];
        final pct = (share / totalAmount) * 100.0;
        result.add(
          BillSplitParticipant(
            name: cleaned[i],
            amount: share,
            percent: double.parse(pct.toStringAsFixed(1)),
            isPaid: i == 0,
          ),
        );
      }
      return right(result);
    }

    if (mode == 'percent') {
      if (customPercents == null || customPercents.length != cleaned.length) {
        return left(
          const ValidationFailure(
            'Số lượng tỷ lệ phần trăm không khớp với số thành viên.',
          ),
        );
      }
      var sumPct = 0.0;
      for (final p in customPercents) {
        if (p < 0) {
          return left(
            const ValidationFailure('Phần trăm từng người không thể âm.'),
          );
        }
        sumPct += p;
      }
      if ((sumPct - 100.0).abs() > 0.05) {
        return left(
          ValidationFailure(
            'Tổng tỷ lệ phần trăm (${sumPct.toStringAsFixed(1)}%) phải bằng 100%.',
          ),
        );
      }

      final result = <BillSplitParticipant>[];
      var allocated = 0;
      for (var i = 0; i < cleaned.length; i++) {
        final pct = customPercents[i];
        final share = i == cleaned.length - 1
            ? (totalAmount - allocated)
            : ((totalAmount * pct) / 100.0).round();
        allocated += share;
        result.add(
          BillSplitParticipant(
            name: cleaned[i],
            amount: share,
            percent: double.parse(pct.toStringAsFixed(1)),
            isPaid: i == 0,
          ),
        );
      }
      return right(result);
    }

    return left(
      const ValidationFailure('Chế độ chia hóa đơn không hợp lệ.'),
    );
  }

  static FinanceReportSnapshot computeReport(
    List<FinanceTransaction> txs, {
    required FinanceReportPeriod period,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);

    late final DateTime currentStart;
    late final DateTime currentEnd;
    late final DateTime prevStart;
    late final DateTime prevEnd;

    final buckets = <ReportPeriodBucket>[];

    switch (period) {
      case FinanceReportPeriod.week:
        final weekdayOffset = today.weekday - 1;
        currentStart = today.subtract(Duration(days: weekdayOffset));
        currentEnd = currentStart.add(const Duration(days: 7));
        prevStart = currentStart.subtract(const Duration(days: 7));
        prevEnd = currentStart;

        const dayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
        for (var i = 0; i < 7; i++) {
          final dayStart = currentStart.add(Duration(days: i));
          final dayEnd = dayStart.add(const Duration(days: 1));
          buckets.add(
            _bucketForRange(txs, dayLabels[i], dayStart, dayEnd),
          );
        }
      case FinanceReportPeriod.month:
        currentStart = DateTime(today.year, today.month, 1);
        currentEnd = DateTime(today.year, today.month + 1, 1);
        prevStart = DateTime(today.year, today.month - 1, 1);
        prevEnd = currentStart;

        final daysInMonth = currentEnd.difference(currentStart).inDays;
        final ranges = [
          ('Tuần 1', 1, 8),
          ('Tuần 2', 8, 15),
          ('Tuần 3', 15, 22),
          ('Tuần 4', 22, daysInMonth + 1),
        ];
        for (final r in ranges) {
          final start = DateTime(today.year, today.month, r.$2);
          final end = DateTime(today.year, today.month, r.$3);
          buckets.add(_bucketForRange(txs, r.$1, start, end));
        }
      case FinanceReportPeriod.semester:
        // 5 tháng gần nhất (1 học kỳ)
        currentStart = DateTime(today.year, today.month - 4, 1);
        currentEnd = DateTime(today.year, today.month + 1, 1);
        prevStart = DateTime(today.year, today.month - 9, 1);
        prevEnd = currentStart;

        for (var offset = 4; offset >= 0; offset--) {
          final mStart = DateTime(today.year, today.month - offset, 1);
          final mEnd = DateTime(today.year, today.month - offset + 1, 1);
          buckets.add(
            _bucketForRange(txs, 'T${mStart.month}', mStart, mEnd),
          );
        }
    }

    final currentTxs = txs.where((tx) {
      final d = tx.transactionDate;
      return !d.isBefore(currentStart) && d.isBefore(currentEnd);
    }).toList();

    final prevTxs = txs.where((tx) {
      final d = tx.transactionDate;
      return !d.isBefore(prevStart) && d.isBefore(prevEnd);
    }).toList();

    final currentSummary = computeSummary(currentTxs);
    final prevSummary = computeSummary(prevTxs);

    double? deltaPercent;
    if (prevSummary.totalExpense > 0) {
      deltaPercent = ((currentSummary.totalExpense - prevSummary.totalExpense) /
              prevSummary.totalExpense) *
          100.0;
    }

    return FinanceReportSnapshot(
      period: period,
      totalIncome: currentSummary.totalIncome,
      totalExpense: currentSummary.totalExpense,
      previousIncome: prevSummary.totalIncome,
      previousExpense: prevSummary.totalExpense,
      expenseDeltaPercent: deltaPercent,
      buckets: buckets,
      categoryBreakdown: computeExpenseBreakdown(currentTxs),
    );
  }

  static ReportPeriodBucket _bucketForRange(
    List<FinanceTransaction> txs,
    String label,
    DateTime start,
    DateTime end,
  ) {
    var income = 0;
    var expense = 0;
    for (final tx in txs) {
      final d = tx.transactionDate;
      if (!d.isBefore(start) && d.isBefore(end)) {
        if (tx.type == TransactionType.income) {
          income += tx.amount;
        } else {
          expense += tx.amount;
        }
      }
    }
    return ReportPeriodBucket(label: label, income: income, expense: expense);
  }
}
