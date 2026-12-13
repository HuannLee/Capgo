import 'package:capgo/features/finance/domain/entities/finance_entities.dart';
import 'package:capgo/features/finance/domain/services/finance_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 11, 10, 0);

  FinanceTransaction buildTx({
    required String id,
    required TransactionType type,
    required int amount,
    required String category,
    DateTime? date,
  }) {
    return FinanceTransaction(
      id: id,
      userId: 'u1',
      type: type,
      amount: amount,
      category: category,
      transactionDate: date ?? now,
      updatedAt: now,
    );
  }

  group('FinanceCalculator', () {
    test('formatVnd formats Vietnamese currency properly', () {
      expect(FinanceCalculator.formatVnd(1500000), '1.500.000 đ');
      expect(FinanceCalculator.formatVnd(50000), '50.000 đ');
      expect(FinanceCalculator.formatVnd(0), '0 đ');
      expect(FinanceCalculator.formatVnd(-25000), '-25.000 đ');
    });

    test('computeSummary and computeExpenseBreakdown calculate totals & ratios', () {
      final txs = [
        buildTx(
          id: '1',
          type: TransactionType.income,
          amount: 2000000,
          category: 'Thu nhập',
        ),
        buildTx(
          id: '2',
          type: TransactionType.expense,
          amount: 600000,
          category: 'Ăn uống',
        ),
        buildTx(
          id: '3',
          type: TransactionType.expense,
          amount: 400000,
          category: 'Di chuyển',
        ),
      ];

      final summary = FinanceCalculator.computeSummary(txs);
      expect(summary.totalIncome, 2000000);
      expect(summary.totalExpense, 1000000);
      expect(summary.balance, 1000000);

      final breakdown = FinanceCalculator.computeExpenseBreakdown(
        txs,
        monthKey: '2026-12',
      );
      expect(breakdown.length, 2);
      expect(breakdown.first.category, 'Ăn uống');
      expect(breakdown.first.ratio, closeTo(0.6, 0.001));
    });

    test('evaluateBudgets detects near-limit (>=80%) and over-limit (>100%)', () {
      final txs = [
        buildTx(
          id: '1',
          type: TransactionType.expense,
          amount: 850000,
          category: 'Ăn uống',
        ),
        buildTx(
          id: '2',
          type: TransactionType.expense,
          amount: 600000,
          category: 'Di chuyển',
        ),
      ];
      final budgets = [
        CategoryBudget(
          id: 'b1',
          userId: 'u1',
          category: 'Ăn uống',
          monthKey: '2026-12',
          limitAmount: 1000000,
          alertEnabled: true,
          alertThresholdPercent: 80,
          updatedAt: now,
        ),
        CategoryBudget(
          id: 'b2',
          userId: 'u1',
          category: 'Di chuyển',
          monthKey: '2026-12',
          limitAmount: 500000,
          alertEnabled: true,
          alertThresholdPercent: 80,
          updatedAt: now,
        ),
      ];

      final statuses = FinanceCalculator.evaluateBudgets(
        budgets,
        txs,
        monthKey: '2026-12',
      );
      final transport =
          statuses.firstWhere((s) => s.budget.category == 'Di chuyển');
      final food = statuses.firstWhere((s) => s.budget.category == 'Ăn uống');

      expect(transport.isOverLimit, isTrue);
      expect(transport.isNearLimit, isFalse);
      expect(food.isOverLimit, isFalse);
      expect(food.isNearLimit, isTrue);
      expect(food.spentPercent, closeTo(85.0, 0.1));
    });

    test('computeBillSplit supports equal, custom amount, and custom percent', () {
      final equal = FinanceCalculator.computeBillSplit(
        totalAmount: 100000,
        mode: 'equal',
        names: ['An', 'Duy', 'Khôi'],
      );
      expect(equal.isRight(), isTrue);
      equal.fold((_) => fail('Should succeed'), (list) {
        final sum = list.fold<int>(0, (s, e) => s + e.amount);
        expect(sum, 100000);
        expect(list.first.isPaid, isTrue);
        expect(list[1].isPaid, isFalse);
      });

      final badAmount = FinanceCalculator.computeBillSplit(
        totalAmount: 100000,
        mode: 'amount',
        names: ['An', 'Duy'],
        customAmounts: [60000, 30000],
      );
      expect(badAmount.isLeft(), isTrue);

      final goodPercent = FinanceCalculator.computeBillSplit(
        totalAmount: 200000,
        mode: 'percent',
        names: ['An', 'Duy'],
        customPercents: [40, 60],
      );
      expect(goodPercent.isRight(), isTrue);
      goodPercent.fold((_) => fail('Should succeed'), (list) {
        expect(list[0].amount, 80000);
        expect(list[1].amount, 120000);
      });
    });

    test('computeMonthlySavingsSuggestion calculates remaining monthly target', () {
      final monthly = FinanceCalculator.computeMonthlySavingsSuggestion(
        targetAmount: 3000000,
        currentAmount: 1000000,
        targetDate: DateTime(2027, 4, 11),
        now: now,
      );
      expect(monthly, 500000);
    });

    test('computeReport computes buckets across week/month/semester', () {
      final txs = [
        buildTx(
          id: '1',
          type: TransactionType.income,
          amount: 1000000,
          category: 'Thu nhập',
          date: DateTime(2026, 12, 10),
        ),
        buildTx(
          id: '2',
          type: TransactionType.expense,
          amount: 300000,
          category: 'Ăn uống',
          date: DateTime(2026, 12, 10),
        ),
      ];

      final week = FinanceCalculator.computeReport(
        txs,
        period: FinanceReportPeriod.week,
        now: now,
      );
      expect(week.buckets.length, 7);
      expect(week.totalIncome, 1000000);
      expect(week.totalExpense, 300000);

      final semester = FinanceCalculator.computeReport(
        txs,
        period: FinanceReportPeriod.semester,
        now: now,
      );
      expect(semester.buckets.length, 5);
    });
  });
}
