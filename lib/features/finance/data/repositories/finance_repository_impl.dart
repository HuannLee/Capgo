import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/repositories/finance_repository.dart';
import '../../domain/services/finance_calculator.dart';
import '../datasources/finance_local_datasource.dart';

class FinanceRepositoryImpl implements FinanceRepository {
  final FinanceLocalDataSource _local;
  final SyncEngine _syncEngine;
  final Uuid _uuid = const Uuid();

  FinanceRepositoryImpl({
    required FinanceLocalDataSource local,
    required SyncEngine syncEngine,
  })  : _local = local,
        _syncEngine = syncEngine;

  @override
  Future<Either<Failure, FinanceDashboardData>> loadDashboard({
    required String userId,
    String? userEmail,
    String? displayName,
  }) async {
    try {
      await _local.seedDemoIfNeeded(
        userId: userId,
        userEmail: userEmail,
        displayName: displayName,
      );
      final data = await _local.loadDashboard(userId);
      return right(data);
    } on Exception {
      return left(
        const CacheFailure('Không thể tải dữ liệu tài chính từ bộ nhớ đệm.'),
      );
    }
  }

  @override
  Future<Either<Failure, FinanceTransaction>> saveTransaction({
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
    try {
      final now = DateTime.now();
      final tx = FinanceTransaction(
        id: transactionId ?? _uuid.v4(),
        userId: userId,
        type: type,
        amount: amount,
        category: category,
        note: note,
        merchantName: merchantName,
        receiptImageUrl: receiptImageUrl,
        ocrRawText: ocrRawText,
        ocrLatencyMs: ocrLatencyMs,
        transactionDate: transactionDate,
        updatedAt: now,
      );
      final saved = await _local.saveTransaction(tx);
      await _enqueueTransaction(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể lưu giao dịch.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteTransaction({
    required String userId,
    required String transactionId,
  }) async {
    try {
      await _local.deleteTransaction(
        userId: userId,
        transactionId: transactionId,
      );
      await _syncEngine.enqueue(
        tableName: 'transactions',
        recordId: transactionId,
        operation: SyncOperation.delete,
        payload: {'id': transactionId, 'user_id': userId},
      );
      return right(unit);
    } on Exception {
      return left(const CacheFailure('Không thể xóa giao dịch.'));
    }
  }

  @override
  Future<Either<Failure, CategoryBudget>> upsertBudget({
    required String userId,
    required String category,
    required String monthKey,
    required int limitAmount,
    bool alertEnabled = true,
    int alertThresholdPercent = 80,
  }) async {
    try {
      final now = DateTime.now();
      final budget = CategoryBudget(
        id: _uuid.v4(),
        userId: userId,
        category: category,
        monthKey: monthKey,
        limitAmount: limitAmount,
        alertEnabled: alertEnabled,
        alertThresholdPercent: alertThresholdPercent,
        updatedAt: now,
      );
      final saved = await _local.upsertBudget(budget);
      await _syncEngine.enqueue(
        tableName: 'budgets',
        recordId: saved.id,
        operation: SyncOperation.upsert,
        payload: {
          'id': saved.id,
          'user_id': saved.userId,
          'category': saved.category,
          'month_key': saved.monthKey,
          'limit_amount': saved.limitAmount,
          'alert_enabled': saved.alertEnabled,
          'alert_threshold_percent': saved.alertThresholdPercent,
          'updated_at': saved.updatedAt.toUtc().toIso8601String(),
        },
      );
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể lưu hạn mức ngân sách.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteBudget({
    required String userId,
    required String budgetId,
  }) async {
    try {
      await _local.deleteBudget(userId: userId, budgetId: budgetId);
      await _syncEngine.enqueue(
        tableName: 'budgets',
        recordId: budgetId,
        operation: SyncOperation.delete,
        payload: {'id': budgetId, 'user_id': userId},
      );
      return right(unit);
    } on Exception {
      return left(const CacheFailure('Không thể xóa hạn mức ngân sách.'));
    }
  }

  @override
  Future<Either<Failure, SavingsGoal>> createSavingsGoal({
    required String userId,
    required String title,
    required int targetAmount,
    int currentAmount = 0,
    required DateTime targetDate,
  }) async {
    try {
      final now = DateTime.now();
      final goal = SavingsGoal(
        id: _uuid.v4(),
        userId: userId,
        title: title,
        targetAmount: targetAmount,
        currentAmount: currentAmount,
        targetDate: targetDate,
        monthlySuggestion: FinanceCalculator.computeMonthlySavingsSuggestion(
          targetAmount: targetAmount,
          currentAmount: currentAmount,
          targetDate: targetDate,
          now: now,
        ),
        updatedAt: now,
      );
      final saved = await _local.saveSavingsGoal(goal);
      await _enqueueSavingsGoal(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể tạo hũ tiết kiệm.'));
    }
  }

  @override
  Future<Either<Failure, SavingsGoal>> contributeSavingsGoal({
    required String userId,
    required String goalId,
    required int addAmount,
  }) async {
    try {
      final existing =
          await _local.getSavingsGoal(userId: userId, goalId: goalId);
      if (existing == null) {
        return left(const CacheFailure('Không tìm thấy hũ tiết kiệm.'));
      }
      final now = DateTime.now();
      final nextAmount = existing.currentAmount + addAmount;
      final updated = SavingsGoal(
        id: existing.id,
        userId: existing.userId,
        title: existing.title,
        targetAmount: existing.targetAmount,
        currentAmount: nextAmount,
        targetDate: existing.targetDate,
        monthlySuggestion: FinanceCalculator.computeMonthlySavingsSuggestion(
          targetAmount: existing.targetAmount,
          currentAmount: nextAmount,
          targetDate: existing.targetDate,
          now: now,
        ),
        updatedAt: now,
      );
      final saved = await _local.saveSavingsGoal(updated);
      await _enqueueSavingsGoal(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể nạp tiền vào hũ tiết kiệm.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteSavingsGoal({
    required String userId,
    required String goalId,
  }) async {
    try {
      await _local.deleteSavingsGoal(userId: userId, goalId: goalId);
      await _syncEngine.enqueue(
        tableName: 'savings_goals',
        recordId: goalId,
        operation: SyncOperation.delete,
        payload: {'id': goalId, 'user_id': userId},
      );
      return right(unit);
    } on Exception {
      return left(const CacheFailure('Không thể xóa hũ tiết kiệm.'));
    }
  }

  @override
  Future<Either<Failure, RecurringTransaction>> createRecurring({
    required String userId,
    required String title,
    required TransactionType type,
    required int amount,
    required String category,
    required String frequency,
    required int dayOfPeriod,
    required DateTime nextDueDate,
  }) async {
    try {
      final recurring = RecurringTransaction(
        id: _uuid.v4(),
        userId: userId,
        title: title,
        type: type,
        amount: amount,
        category: category,
        frequency: frequency,
        dayOfPeriod: dayOfPeriod,
        nextDueDate: nextDueDate,
        isActive: true,
        updatedAt: DateTime.now(),
      );
      final saved = await _local.saveRecurring(recurring);
      await _enqueueRecurring(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể tạo giao dịch định kỳ.'));
    }
  }

  @override
  Future<Either<Failure, RecurringTransaction>> toggleRecurringActive({
    required String userId,
    required String recurringId,
    required bool isActive,
  }) async {
    try {
      final existing = await _local.getRecurring(
        userId: userId,
        recurringId: recurringId,
      );
      if (existing == null) {
        return left(const CacheFailure('Không tìm thấy giao dịch định kỳ.'));
      }
      final updated = RecurringTransaction(
        id: existing.id,
        userId: existing.userId,
        title: existing.title,
        type: existing.type,
        amount: existing.amount,
        category: existing.category,
        frequency: existing.frequency,
        dayOfPeriod: existing.dayOfPeriod,
        nextDueDate: existing.nextDueDate,
        isActive: isActive,
        updatedAt: DateTime.now(),
      );
      final saved = await _local.saveRecurring(updated);
      await _enqueueRecurring(saved);
      return right(saved);
    } on Exception {
      return left(
        const CacheFailure('Không thể cập nhật trạng thái định kỳ.'),
      );
    }
  }

  @override
  Future<Either<Failure, RecurringTransaction>> recordRecurringOccurrence({
    required String userId,
    required String recurringId,
  }) async {
    try {
      final existing = await _local.getRecurring(
        userId: userId,
        recurringId: recurringId,
      );
      if (existing == null) {
        return left(const CacheFailure('Không tìm thấy giao dịch định kỳ.'));
      }
      final now = DateTime.now();
      final tx = FinanceTransaction(
        id: _uuid.v4(),
        userId: userId,
        type: existing.type,
        amount: existing.amount,
        category: existing.category,
        note: 'Định kỳ: ${existing.title}',
        merchantName: existing.title,
        transactionDate: now,
        updatedAt: now,
      );
      await _local.saveTransaction(tx);
      await _enqueueTransaction(tx);

      final DateTime nextDue;
      if (existing.frequency == 'weekly') {
        nextDue = existing.nextDueDate.add(const Duration(days: 7));
      } else {
        final targetMonth = existing.nextDueDate.month + 1;
        final nextMonthFirst = DateTime(existing.nextDueDate.year, targetMonth, 1);
        final lastDay = DateTime(nextMonthFirst.year, nextMonthFirst.month + 1, 0).day;
        final clampedDay = existing.dayOfPeriod.clamp(1, lastDay);
        nextDue = DateTime(nextMonthFirst.year, nextMonthFirst.month, clampedDay);
      }

      final updated = RecurringTransaction(
        id: existing.id,
        userId: existing.userId,
        title: existing.title,
        type: existing.type,
        amount: existing.amount,
        category: existing.category,
        frequency: existing.frequency,
        dayOfPeriod: existing.dayOfPeriod,
        nextDueDate: nextDue,
        isActive: existing.isActive,
        updatedAt: now,
      );
      final saved = await _local.saveRecurring(updated);
      await _enqueueRecurring(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể ghi nhận giao dịch định kỳ.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteRecurring({
    required String userId,
    required String recurringId,
  }) async {
    try {
      await _local.deleteRecurring(userId: userId, recurringId: recurringId);
      await _syncEngine.enqueue(
        tableName: 'recurring_transactions',
        recordId: recurringId,
        operation: SyncOperation.delete,
        payload: {'id': recurringId, 'user_id': userId},
      );
      return right(unit);
    } on Exception {
      return left(const CacheFailure('Không thể xóa giao dịch định kỳ.'));
    }
  }

  @override
  Future<Either<Failure, GroupFund>> createGroupFund({
    required String creatorId,
    required String groupName,
    required List<String> memberNames,
  }) async {
    try {
      final fund = GroupFund(
        id: _uuid.v4(),
        creatorId: creatorId,
        groupName: groupName,
        balance: 0,
        memberNames: memberNames,
        updatedAt: DateTime.now(),
      );
      final saved = await _local.saveGroupFund(fund);
      await _enqueueGroupFund(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể tạo quỹ chung nhóm.'));
    }
  }

  @override
  Future<Either<Failure, GroupFundEntry>> addGroupFundEntry({
    required String fundId,
    required String userId,
    required String memberName,
    required String entryType,
    required int amount,
    required String description,
  }) async {
    try {
      final fund = await _local.getGroupFund(fundId);
      if (fund == null) {
        return left(const CacheFailure('Không tìm thấy quỹ nhóm.'));
      }
      final now = DateTime.now();
      final entry = GroupFundEntry(
        id: _uuid.v4(),
        fundId: fundId,
        userId: userId,
        memberName: memberName,
        entryType: entryType,
        amount: amount,
        description: description,
        confirmedCount: 1,
        createdAt: now,
        updatedAt: now,
      );
      final savedEntry = await _local.saveGroupFundEntry(entry);

      final delta = entryType == 'contribution' ? amount : -amount;
      final updatedFund = GroupFund(
        id: fund.id,
        creatorId: fund.creatorId,
        groupName: fund.groupName,
        balance: fund.balance + delta,
        memberNames: fund.memberNames.contains(memberName)
            ? fund.memberNames
            : [...fund.memberNames, memberName],
        updatedAt: now,
      );
      await _local.saveGroupFund(updatedFund);
      await _enqueueGroupFund(updatedFund);
      await _enqueueGroupFundEntry(savedEntry);

      return right(savedEntry);
    } on Exception {
      return left(const CacheFailure('Không thể ghi nhận khoản quỹ nhóm.'));
    }
  }

  @override
  Future<Either<Failure, GroupFundEntry>> confirmGroupFundEntry({
    required String entryId,
  }) async {
    try {
      final existing = await _local.getGroupFundEntry(entryId);
      if (existing == null) {
        return left(const CacheFailure('Không tìm thấy khoản quỹ nhóm.'));
      }
      final updated = GroupFundEntry(
        id: existing.id,
        fundId: existing.fundId,
        userId: existing.userId,
        memberName: existing.memberName,
        entryType: existing.entryType,
        amount: existing.amount,
        description: existing.description,
        confirmedCount: existing.confirmedCount + 1,
        createdAt: existing.createdAt,
        updatedAt: DateTime.now(),
      );
      final saved = await _local.saveGroupFundEntry(updated);
      await _enqueueGroupFundEntry(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể xác nhận khoản chi nhóm.'));
    }
  }

  @override
  Future<Either<Failure, BillSplit>> createBillSplit({
    required String creatorId,
    required String title,
    required int totalAmount,
    required String splitMode,
    required List<BillSplitParticipant> participants,
  }) async {
    try {
      final now = DateTime.now();
      final split = BillSplit(
        id: _uuid.v4(),
        creatorId: creatorId,
        title: title,
        totalAmount: totalAmount,
        splitMode: splitMode,
        participants: participants,
        createdAt: now,
        updatedAt: now,
      );
      final savedSplit = await _local.saveBillSplit(split);
      await _syncEngine.enqueue(
        tableName: 'bill_splits',
        recordId: savedSplit.id,
        operation: SyncOperation.upsert,
        payload: {
          'id': savedSplit.id,
          'creator_id': savedSplit.creatorId,
          'title': savedSplit.title,
          'total_amount': savedSplit.totalAmount,
          'split_mode': savedSplit.splitMode,
          'participants':
              savedSplit.participants.map((p) => p.toJson()).toList(),
          'created_at': savedSplit.createdAt.toUtc().toIso8601String(),
          'updated_at': savedSplit.updatedAt.toUtc().toIso8601String(),
        },
      );

      // Tự sinh công nợ cần thu cho từng thành viên chưa thanh toán
      for (final p in participants) {
        if (p.isPaid || p.amount <= 0) continue;
        final debt = DebtRecord(
          id: _uuid.v4(),
          userId: creatorId,
          counterpartyName: p.name,
          direction: 'receivable',
          amount: p.amount,
          description: 'Chia hóa đơn: $title',
          dueDate: now.add(const Duration(days: 7)),
          isSettled: false,
          updatedAt: now,
        );
        final savedDebt = await _local.saveDebtRecord(debt);
        await _enqueueDebt(savedDebt);
      }

      return right(savedSplit);
    } on Exception {
      return left(const CacheFailure('Không thể tạo chia hóa đơn nhóm.'));
    }
  }

  @override
  Future<Either<Failure, DebtRecord>> addDebtRecord({
    required String userId,
    required String counterpartyName,
    required String direction,
    required int amount,
    required String description,
    DateTime? dueDate,
  }) async {
    try {
      final debt = DebtRecord(
        id: _uuid.v4(),
        userId: userId,
        counterpartyName: counterpartyName,
        direction: direction,
        amount: amount,
        description: description,
        dueDate: dueDate,
        isSettled: false,
        updatedAt: DateTime.now(),
      );
      final saved = await _local.saveDebtRecord(debt);
      await _enqueueDebt(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể thêm bản ghi công nợ.'));
    }
  }

  @override
  Future<Either<Failure, DebtRecord>> toggleDebtSettled({
    required String userId,
    required String debtId,
    required bool isSettled,
  }) async {
    try {
      final existing = await _local.getDebtRecord(userId: userId, debtId: debtId);
      if (existing == null) {
        return left(const CacheFailure('Không tìm thấy bản ghi công nợ.'));
      }
      final updated = DebtRecord(
        id: existing.id,
        userId: existing.userId,
        counterpartyName: existing.counterpartyName,
        direction: existing.direction,
        amount: existing.amount,
        description: existing.description,
        dueDate: existing.dueDate,
        isSettled: isSettled,
        updatedAt: DateTime.now(),
      );
      final saved = await _local.saveDebtRecord(updated);
      await _enqueueDebt(saved);
      return right(saved);
    } on Exception {
      return left(const CacheFailure('Không thể cập nhật trạng thái công nợ.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteDebtRecord({
    required String userId,
    required String debtId,
  }) async {
    try {
      await _local.deleteDebtRecord(userId: userId, debtId: debtId);
      await _syncEngine.enqueue(
        tableName: 'debt_records',
        recordId: debtId,
        operation: SyncOperation.delete,
        payload: {'id': debtId, 'user_id': userId},
      );
      return right(unit);
    } on Exception {
      return left(const CacheFailure('Không thể xóa bản ghi công nợ.'));
    }
  }

  Future<void> _enqueueTransaction(FinanceTransaction tx) async {
    await _syncEngine.enqueue(
      tableName: 'transactions',
      recordId: tx.id,
      operation: SyncOperation.upsert,
      payload: {
        'id': tx.id,
        'user_id': tx.userId,
        'type': tx.type.storageValue,
        'amount': tx.amount,
        'category': tx.category,
        'note': tx.note.isEmpty ? null : tx.note,
        'merchant_name': tx.merchantName.isEmpty ? null : tx.merchantName,
        'receipt_image_url': tx.receiptImageUrl,
        'ocr_raw_text': tx.ocrRawText,
        'ocr_latency_ms': tx.ocrLatencyMs,
        'transaction_date': tx.transactionDate.toUtc().toIso8601String(),
        'updated_at': tx.updatedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _enqueueSavingsGoal(SavingsGoal goal) async {
    await _syncEngine.enqueue(
      tableName: 'savings_goals',
      recordId: goal.id,
      operation: SyncOperation.upsert,
      payload: {
        'id': goal.id,
        'user_id': goal.userId,
        'title': goal.title,
        'target_amount': goal.targetAmount,
        'current_amount': goal.currentAmount,
        'target_date': FinanceCalculator.dateIsoFor(goal.targetDate),
        'monthly_suggestion': goal.monthlySuggestion,
        'updated_at': goal.updatedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _enqueueRecurring(RecurringTransaction recurring) async {
    await _syncEngine.enqueue(
      tableName: 'recurring_transactions',
      recordId: recurring.id,
      operation: SyncOperation.upsert,
      payload: {
        'id': recurring.id,
        'user_id': recurring.userId,
        'title': recurring.title,
        'type': recurring.type.storageValue,
        'amount': recurring.amount,
        'category': recurring.category,
        'frequency': recurring.frequency,
        'day_of_period': recurring.dayOfPeriod,
        'next_due_date': FinanceCalculator.dateIsoFor(recurring.nextDueDate),
        'is_active': recurring.isActive,
        'updated_at': recurring.updatedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _enqueueGroupFund(GroupFund fund) async {
    await _syncEngine.enqueue(
      tableName: 'group_funds',
      recordId: fund.id,
      operation: SyncOperation.upsert,
      payload: {
        'id': fund.id,
        'creator_id': fund.creatorId,
        'group_name': fund.groupName,
        'balance': fund.balance,
        'member_names': fund.memberNames,
        'updated_at': fund.updatedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _enqueueGroupFundEntry(GroupFundEntry entry) async {
    await _syncEngine.enqueue(
      tableName: 'group_fund_entries',
      recordId: entry.id,
      operation: SyncOperation.upsert,
      payload: {
        'id': entry.id,
        'fund_id': entry.fundId,
        'user_id': entry.userId,
        'member_name': entry.memberName,
        'entry_type': entry.entryType,
        'amount': entry.amount,
        'description': entry.description,
        'confirmed_count': entry.confirmedCount,
        'created_at': entry.createdAt.toUtc().toIso8601String(),
        'updated_at': entry.updatedAt.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> _enqueueDebt(DebtRecord debt) async {
    await _syncEngine.enqueue(
      tableName: 'debt_records',
      recordId: debt.id,
      operation: SyncOperation.upsert,
      payload: {
        'id': debt.id,
        'user_id': debt.userId,
        'counterparty_name': debt.counterpartyName,
        'direction': debt.direction,
        'amount': debt.amount,
        'description': debt.description,
        'due_date': debt.dueDate == null
            ? null
            : FinanceCalculator.dateIsoFor(debt.dueDate!),
        'is_settled': debt.isSettled,
        'updated_at': debt.updatedAt.toUtc().toIso8601String(),
      },
    );
  }
}
