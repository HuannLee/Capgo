import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/finance_entities.dart';
import '../repositories/finance_repository.dart';
import '../services/finance_calculator.dart';

class GetFinanceDashboardUseCase {
  final FinanceRepository _repository;
  const GetFinanceDashboardUseCase(this._repository);

  Future<Either<Failure, FinanceDashboardData>> call({
    required String userId,
    String? userEmail,
    String? displayName,
  }) =>
      _repository.loadDashboard(
        userId: userId,
        userEmail: userEmail,
        displayName: displayName,
      );
}

class SaveTransactionUseCase {
  final FinanceRepository _repository;
  const SaveTransactionUseCase(this._repository);

  Future<Either<Failure, FinanceTransaction>> call({
    required String userId,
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
    if (amount <= 0) {
      return left(
        const ValidationFailure('Số tiền giao dịch phải lớn hơn 0 đ.'),
      );
    }
    if (!FinanceCategories.all.contains(category)) {
      return left(
        const ValidationFailure('Danh mục giao dịch không hợp lệ.'),
      );
    }
    return _repository.saveTransaction(
      userId: userId,
      transactionId: transactionId,
      type: type,
      amount: amount,
      category: category,
      note: note.trim(),
      merchantName: merchantName.trim(),
      receiptImageUrl: receiptImageUrl,
      ocrRawText: ocrRawText,
      ocrLatencyMs: ocrLatencyMs,
      transactionDate: transactionDate,
    );
  }
}

class DeleteTransactionUseCase {
  final FinanceRepository _repository;
  const DeleteTransactionUseCase(this._repository);

  Future<Either<Failure, Unit>> call({
    required String userId,
    required String transactionId,
  }) =>
      _repository.deleteTransaction(
        userId: userId,
        transactionId: transactionId,
      );
}

class ManageBudgetsUseCase {
  final FinanceRepository _repository;
  const ManageBudgetsUseCase(this._repository);

  Future<Either<Failure, CategoryBudget>> upsert({
    required String userId,
    required String category,
    required String monthKey,
    required int limitAmount,
    bool alertEnabled = true,
    int alertThresholdPercent = 80,
  }) async {
    if (limitAmount <= 0) {
      return left(
        const ValidationFailure('Hạn mức ngân sách phải lớn hơn 0 đ.'),
      );
    }
    if (alertThresholdPercent < 10 || alertThresholdPercent > 100) {
      return left(
        const ValidationFailure('Ngưỡng cảnh báo phải từ 10% đến 100%.'),
      );
    }
    if (!FinanceCategories.expense.contains(category)) {
      return left(
        const ValidationFailure('Danh mục ngân sách không hợp lệ.'),
      );
    }
    return _repository.upsertBudget(
      userId: userId,
      category: category,
      monthKey: monthKey,
      limitAmount: limitAmount,
      alertEnabled: alertEnabled,
      alertThresholdPercent: alertThresholdPercent,
    );
  }

  Future<Either<Failure, Unit>> delete({
    required String userId,
    required String budgetId,
  }) =>
      _repository.deleteBudget(userId: userId, budgetId: budgetId);
}

class ManageSavingsUseCase {
  final FinanceRepository _repository;
  const ManageSavingsUseCase(this._repository);

  Future<Either<Failure, SavingsGoal>> createGoal({
    required String userId,
    required String title,
    required int targetAmount,
    int currentAmount = 0,
    required DateTime targetDate,
  }) async {
    if (title.trim().isEmpty) {
      return left(
        const ValidationFailure('Vui lòng nhập tên mục tiêu tiết kiệm.'),
      );
    }
    if (targetAmount <= 0) {
      return left(
        const ValidationFailure('Số tiền mục tiêu phải lớn hơn 0 đ.'),
      );
    }
    if (currentAmount < 0) {
      return left(
        const ValidationFailure('Số tiền hiện có không thể âm.'),
      );
    }
    return _repository.createSavingsGoal(
      userId: userId,
      title: title.trim(),
      targetAmount: targetAmount,
      currentAmount: currentAmount,
      targetDate: targetDate,
    );
  }

  Future<Either<Failure, SavingsGoal>> contribute({
    required String userId,
    required String goalId,
    required int addAmount,
  }) async {
    if (addAmount <= 0) {
      return left(
        const ValidationFailure('Số tiền nạp vào hũ phải lớn hơn 0 đ.'),
      );
    }
    return _repository.contributeSavingsGoal(
      userId: userId,
      goalId: goalId,
      addAmount: addAmount,
    );
  }

  Future<Either<Failure, Unit>> deleteGoal({
    required String userId,
    required String goalId,
  }) =>
      _repository.deleteSavingsGoal(userId: userId, goalId: goalId);
}

class ManageRecurringUseCase {
  final FinanceRepository _repository;
  const ManageRecurringUseCase(this._repository);

  Future<Either<Failure, RecurringTransaction>> create({
    required String userId,
    required String title,
    required TransactionType type,
    required int amount,
    required String category,
    required String frequency,
    required int dayOfPeriod,
    required DateTime nextDueDate,
  }) async {
    if (title.trim().isEmpty) {
      return left(
        const ValidationFailure('Vui lòng nhập tên giao dịch định kỳ.'),
      );
    }
    if (amount <= 0) {
      return left(
        const ValidationFailure('Số tiền định kỳ phải lớn hơn 0 đ.'),
      );
    }
    if (frequency != 'weekly' && frequency != 'monthly') {
      return left(
        const ValidationFailure('Chu kỳ lặp chỉ hỗ trợ hằng tuần hoặc hằng tháng.'),
      );
    }
    return _repository.createRecurring(
      userId: userId,
      title: title.trim(),
      type: type,
      amount: amount,
      category: category,
      frequency: frequency,
      dayOfPeriod: dayOfPeriod,
      nextDueDate: nextDueDate,
    );
  }

  Future<Either<Failure, RecurringTransaction>> toggleActive({
    required String userId,
    required String recurringId,
    required bool isActive,
  }) =>
      _repository.toggleRecurringActive(
        userId: userId,
        recurringId: recurringId,
        isActive: isActive,
      );

  Future<Either<Failure, RecurringTransaction>> recordOccurrence({
    required String userId,
    required String recurringId,
  }) =>
      _repository.recordRecurringOccurrence(
        userId: userId,
        recurringId: recurringId,
      );

  Future<Either<Failure, Unit>> delete({
    required String userId,
    required String recurringId,
  }) =>
      _repository.deleteRecurring(userId: userId, recurringId: recurringId);
}

class ManageGroupFinanceUseCase {
  final FinanceRepository _repository;
  const ManageGroupFinanceUseCase(this._repository);

  Future<Either<Failure, GroupFund>> createFund({
    required String creatorId,
    required String groupName,
    required List<String> memberNames,
  }) async {
    if (groupName.trim().isEmpty) {
      return left(const ValidationFailure('Vui lòng nhập tên quỹ nhóm.'));
    }
    final cleanedMembers =
        memberNames.map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (cleanedMembers.isEmpty) {
      return left(
        const ValidationFailure('Cần ít nhất 1 thành viên trong quỹ nhóm.'),
      );
    }
    return _repository.createGroupFund(
      creatorId: creatorId,
      groupName: groupName.trim(),
      memberNames: cleanedMembers,
    );
  }

  Future<Either<Failure, GroupFundEntry>> addFundEntry({
    required String fundId,
    required String userId,
    required String memberName,
    required String entryType,
    required int amount,
    required String description,
  }) async {
    if (memberName.trim().isEmpty) {
      return left(const ValidationFailure('Vui lòng nhập tên thành viên.'));
    }
    if (amount <= 0) {
      return left(const ValidationFailure('Số tiền phải lớn hơn 0 đ.'));
    }
    if (entryType != 'contribution' && entryType != 'expense') {
      return left(const ValidationFailure('Loại ghi nhận quỹ không hợp lệ.'));
    }
    return _repository.addGroupFundEntry(
      fundId: fundId,
      userId: userId,
      memberName: memberName.trim(),
      entryType: entryType,
      amount: amount,
      description: description.trim().isEmpty
          ? (entryType == 'contribution' ? 'Đóng góp quỹ nhóm' : 'Chi tiêu nhóm')
          : description.trim(),
    );
  }

  Future<Either<Failure, GroupFundEntry>> confirmFundEntry({
    required String entryId,
  }) =>
      _repository.confirmGroupFundEntry(entryId: entryId);

  Future<Either<Failure, BillSplit>> createBillSplit({
    required String creatorId,
    required String title,
    required int totalAmount,
    required String splitMode,
    required List<String> names,
    List<int>? customAmounts,
    List<double>? customPercents,
  }) async {
    if (title.trim().isEmpty) {
      return left(
        const ValidationFailure('Vui lòng nhập tên hóa đơn cần chia.'),
      );
    }

    final splitResult = FinanceCalculator.computeBillSplit(
      totalAmount: totalAmount,
      mode: splitMode,
      names: names,
      customAmounts: customAmounts,
      customPercents: customPercents,
    );

    return splitResult.fold(
      left,
      (participants) => _repository.createBillSplit(
        creatorId: creatorId,
        title: title.trim(),
        totalAmount: totalAmount,
        splitMode: splitMode,
        participants: participants,
      ),
    );
  }

  Future<Either<Failure, DebtRecord>> addDebt({
    required String userId,
    required String counterpartyName,
    required String direction,
    required int amount,
    required String description,
    DateTime? dueDate,
  }) async {
    if (counterpartyName.trim().isEmpty) {
      return left(const ValidationFailure('Vui lòng nhập tên đối tác công nợ.'));
    }
    if (amount <= 0) {
      return left(const ValidationFailure('Số tiền công nợ phải lớn hơn 0 đ.'));
    }
    if (direction != 'payable' && direction != 'receivable') {
      return left(const ValidationFailure('Loại công nợ không hợp lệ.'));
    }
    return _repository.addDebtRecord(
      userId: userId,
      counterpartyName: counterpartyName.trim(),
      direction: direction,
      amount: amount,
      description: description.trim().isEmpty
          ? 'Công nợ sinh viên'
          : description.trim(),
      dueDate: dueDate,
    );
  }

  Future<Either<Failure, DebtRecord>> toggleDebtSettled({
    required String userId,
    required String debtId,
    required bool isSettled,
  }) =>
      _repository.toggleDebtSettled(
        userId: userId,
        debtId: debtId,
        isSettled: isSettled,
      );

  Future<Either<Failure, Unit>> deleteDebt({
    required String userId,
    required String debtId,
  }) =>
      _repository.deleteDebtRecord(userId: userId, debtId: debtId);
}
