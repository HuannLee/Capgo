import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ai/ocr_service.dart';
import '../../../../core/ai/receipt_parser.dart';
import '../../../../core/di/injection_container.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';
import '../../domain/usecases/finance_usecases.dart';

class OcrReceiptScanResult {
  final ParsedReceipt parsed;
  final int latencyMs;
  final int blockCount;
  final String? imagePath;

  const OcrReceiptScanResult({
    required this.parsed,
    required this.latencyMs,
    required this.blockCount,
    this.imagePath,
  });
}

class FinanceState {
  final bool isLoading;
  final String? errorMessage;
  final String selectedMonthKey;
  final FinanceDashboardData dashboard;

  const FinanceState({
    this.isLoading = false,
    this.errorMessage,
    required this.selectedMonthKey,
    this.dashboard = const FinanceDashboardData(),
  });

  FinanceSummary get summary =>
      FinanceCalculator.computeSummary(dashboard.transactions);

  List<CategoryBreakdownItem> get expenseBreakdown =>
      FinanceCalculator.computeExpenseBreakdown(
        dashboard.transactions,
        monthKey: selectedMonthKey,
      );

  List<BudgetStatus> get budgetStatuses => FinanceCalculator.evaluateBudgets(
        dashboard.budgets,
        dashboard.transactions,
        monthKey: selectedMonthKey,
      );

  List<BudgetStatus> get alertBudgets =>
      budgetStatuses.where((b) => b.isOverLimit || b.isNearLimit).toList();

  FinanceState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? selectedMonthKey,
    FinanceDashboardData? dashboard,
  }) {
    return FinanceState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      selectedMonthKey: selectedMonthKey ?? this.selectedMonthKey,
      dashboard: dashboard ?? this.dashboard,
    );
  }
}

class FinanceController extends Notifier<FinanceState> {
  @override
  FinanceState build() {
    final user = ref.watch(authControllerProvider).user;
    final monthKey = FinanceCalculator.monthKeyFor(DateTime.now());
    if (user == null || !sl.isRegistered<GetFinanceDashboardUseCase>()) {
      return FinanceState(selectedMonthKey: monthKey);
    }
    Future.microtask(
      () => loadDashboard(
        userId: user.id,
        userEmail: user.email,
        displayName: user.fullName,
      ),
    );
    return FinanceState(isLoading: true, selectedMonthKey: monthKey);
  }

  String? get _activeUserId => ref.read(authControllerProvider).user?.id;

  void setSelectedMonthKey(String monthKey) {
    state = state.copyWith(selectedMonthKey: monthKey);
  }

  Future<void> loadDashboard({
    String? userId,
    String? userEmail,
    String? displayName,
  }) async {
    final user = ref.read(authControllerProvider).user;
    final targetUserId = userId ?? user?.id;
    if (targetUserId == null ||
        !sl.isRegistered<GetFinanceDashboardUseCase>()) {
      state = state.copyWith(isLoading: false);
      return;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    final res = await sl<GetFinanceDashboardUseCase>()(
      userId: targetUserId,
      userEmail: userEmail ?? user?.email,
      displayName: displayName ?? user?.fullName,
    );
    res.fold(
      (f) => state = state.copyWith(isLoading: false, errorMessage: f.message),
      (data) => state = state.copyWith(
        isLoading: false,
        dashboard: data,
        clearError: true,
      ),
    );
  }

  Future<String?> saveTransaction({
    String? transactionId,
    required TransactionType type,
    required int amount,
    required String category,
    String note = '',
    String merchantName = '',
    String? receiptImageUrl,
    String? ocrRawText,
    int? ocrLatencyMs,
    required DateTime transactionDate,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập để lưu giao dịch.';
    final res = await sl<SaveTransactionUseCase>()(
      userId: uid,
      transactionId: transactionId,
      type: type,
      amount: amount,
      category: category,
      note: note,
      merchantName: merchantName,
      receiptImageUrl: receiptImageUrl,
      ocrRawText: ocrRawText,
      ocrLatencyMs: ocrLatencyMs,
      transactionDate: transactionDate,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> deleteTransaction(String transactionId) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<DeleteTransactionUseCase>()(
      userId: uid,
      transactionId: transactionId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> upsertBudget({
    required String category,
    required String monthKey,
    required int limitAmount,
    bool alertEnabled = true,
    int alertThresholdPercent = 80,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageBudgetsUseCase>().upsert(
      userId: uid,
      category: category,
      monthKey: monthKey,
      limitAmount: limitAmount,
      alertEnabled: alertEnabled,
      alertThresholdPercent: alertThresholdPercent,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> deleteBudget(String budgetId) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageBudgetsUseCase>().delete(
      userId: uid,
      budgetId: budgetId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> createSavingsGoal({
    required String title,
    required int targetAmount,
    int currentAmount = 0,
    required DateTime targetDate,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageSavingsUseCase>().createGoal(
      userId: uid,
      title: title,
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      targetDate: targetDate,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> contributeSavingsGoal({
    required String goalId,
    required int addAmount,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageSavingsUseCase>().contribute(
      userId: uid,
      goalId: goalId,
      addAmount: addAmount,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> deleteSavingsGoal(String goalId) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageSavingsUseCase>().deleteGoal(
      userId: uid,
      goalId: goalId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> createRecurring({
    required String title,
    required TransactionType type,
    required int amount,
    required String category,
    required String frequency,
    required int dayOfPeriod,
    required DateTime nextDueDate,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageRecurringUseCase>().create(
      userId: uid,
      title: title,
      type: type,
      amount: amount,
      category: category,
      frequency: frequency,
      dayOfPeriod: dayOfPeriod,
      nextDueDate: nextDueDate,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> toggleRecurringActive({
    required String recurringId,
    required bool isActive,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageRecurringUseCase>().toggleActive(
      userId: uid,
      recurringId: recurringId,
      isActive: isActive,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> recordRecurringOccurrence(String recurringId) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageRecurringUseCase>().recordOccurrence(
      userId: uid,
      recurringId: recurringId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> deleteRecurring(String recurringId) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageRecurringUseCase>().delete(
      userId: uid,
      recurringId: recurringId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> createGroupFund({
    required String groupName,
    required List<String> memberNames,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageGroupFinanceUseCase>().createFund(
      creatorId: uid,
      groupName: groupName,
      memberNames: memberNames,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> addGroupFundEntry({
    required String fundId,
    required String memberName,
    required String entryType,
    required int amount,
    required String description,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageGroupFinanceUseCase>().addFundEntry(
      fundId: fundId,
      userId: uid,
      memberName: memberName,
      entryType: entryType,
      amount: amount,
      description: description,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> confirmGroupFundEntry(String entryId) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageGroupFinanceUseCase>().confirmFundEntry(
      entryId: entryId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> createBillSplit({
    required String title,
    required int totalAmount,
    required String splitMode,
    required List<String> names,
    List<int>? customAmounts,
    List<double>? customPercents,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageGroupFinanceUseCase>().createBillSplit(
      creatorId: uid,
      title: title,
      totalAmount: totalAmount,
      splitMode: splitMode,
      names: names,
      customAmounts: customAmounts,
      customPercents: customPercents,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> addDebtRecord({
    required String counterpartyName,
    required String direction,
    required int amount,
    required String description,
    DateTime? dueDate,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageGroupFinanceUseCase>().addDebt(
      userId: uid,
      counterpartyName: counterpartyName,
      direction: direction,
      amount: amount,
      description: description,
      dueDate: dueDate,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> toggleDebtSettled({
    required String debtId,
    required bool isSettled,
  }) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageGroupFinanceUseCase>().toggleDebtSettled(
      userId: uid,
      debtId: debtId,
      isSettled: isSettled,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  Future<String?> deleteDebtRecord(String debtId) async {
    final uid = _activeUserId;
    if (uid == null) return 'Bạn cần đăng nhập.';
    final res = await sl<ManageGroupFinanceUseCase>().deleteDebt(
      userId: uid,
      debtId: debtId,
    );
    return res.fold(
      (f) => f.message,
      (_) async {
        await loadDashboard(userId: uid);
        return null;
      },
    );
  }

  /// Chạy On-Device ML Kit OCR trên ảnh hóa đơn và tách dữ liệu VND/Ngày.
  Future<OcrReceiptScanResult> scanReceiptFile(String path) async {
    final ocr = sl.isRegistered<OcrService>() ? sl<OcrService>() : OcrService();
    final result = await ocr.processFilePath(path);
    final parsed = ReceiptParser.parse(result.fullText);
    return OcrReceiptScanResult(
      parsed: parsed,
      latencyMs: result.latencyMs,
      blockCount: result.blockCount,
      imagePath: path,
    );
  }

  /// Phân tích nhanh chuỗi OCR hóa đơn mẫu khi chạy kiểm thử trên giả lập không có camera.
  OcrReceiptScanResult parseSampleReceipt(String rawText) {
    final sw = Stopwatch()..start();
    final parsed = ReceiptParser.parse(rawText);
    sw.stop();
    return OcrReceiptScanResult(
      parsed: parsed,
      latencyMs: sw.elapsedMilliseconds == 0 ? 18 : sw.elapsedMilliseconds,
      blockCount: rawText.split('\n').where((l) => l.trim().isNotEmpty).length,
    );
  }
}

final financeControllerProvider =
    NotifierProvider<FinanceController, FinanceState>(
  FinanceController.new,
);
