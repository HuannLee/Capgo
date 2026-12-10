import 'package:capgo/core/theme/app_theme.dart';
import 'package:capgo/features/finance/domain/entities/finance_entities.dart';
import 'package:capgo/features/finance/presentation/controllers/finance_controller.dart';
import 'package:capgo/features/finance/presentation/screens/finance_overview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFinanceController extends FinanceController {
  final FinanceState _initialState;
  _FakeFinanceController(this._initialState);

  @override
  FinanceState build() => _initialState;
}

void main() {
  testWidgets(
      'FinanceOverviewScreen displays balance hero, quick OCR action, and transactions in Light Mode',
      (tester) async {
    final now = DateTime(2026, 12, 11);
    final seededState = FinanceState(
      selectedMonthKey: '2026-12',
      dashboard: FinanceDashboardData(
        transactions: [
          FinanceTransaction(
            id: 'tx-1',
            userId: 'u1',
            type: TransactionType.income,
            amount: 2000000,
            category: 'Thu nhập',
            merchantName: 'Gia đình',
            transactionDate: now,
            updatedAt: now,
          ),
          FinanceTransaction(
            id: 'tx-2',
            userId: 'u1',
            type: TransactionType.expense,
            amount: 50000,
            category: 'Ăn uống',
            merchantName: 'BẾP NHỎ SINH VIÊN',
            note: 'Cơm trưa',
            ocrLatencyMs: 120,
            transactionDate: now,
            updatedAt: now,
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          financeControllerProvider.overrideWith(
            () => _FakeFinanceController(seededState),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const FinanceOverviewScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Tài chính sinh viên'), findsOneWidget);
    expect(find.text('1.950.000 đ'), findsOneWidget);
    expect(find.text('Quét OCR'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('BẾP NHỎ SINH VIÊN'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('BẾP NHỎ SINH VIÊN'), findsOneWidget);
  });

  testWidgets('FinanceOverviewScreen shows EmptyStateView in Dark Mode when empty',
      (tester) async {
    const emptyState = FinanceState(
      selectedMonthKey: '2026-12',
      dashboard: FinanceDashboardData(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          financeControllerProvider.overrideWith(
            () => _FakeFinanceController(emptyState),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const FinanceOverviewScreen(),
        ),
      ),
    );
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('Chưa có giao dịch nào'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Chưa có giao dịch nào'), findsOneWidget);
    expect(find.text('Thêm giao dịch đầu tiên'), findsOneWidget);
  });
}
