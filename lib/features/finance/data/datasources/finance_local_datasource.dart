import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';

abstract class FinanceLocalDataSource {
  Future<void> seedDemoIfNeeded({
    required String userId,
    String? userEmail,
    String? displayName,
  });

  Future<FinanceDashboardData> loadDashboard(String userId);

  Future<FinanceTransaction> saveTransaction(FinanceTransaction tx);

  Future<void> deleteTransaction({
    required String userId,
    required String transactionId,
  });

  Future<CategoryBudget> upsertBudget(CategoryBudget budget);

  Future<void> deleteBudget({
    required String userId,
    required String budgetId,
  });

  Future<SavingsGoal> saveSavingsGoal(SavingsGoal goal);

  Future<SavingsGoal?> getSavingsGoal({
    required String userId,
    required String goalId,
  });

  Future<void> deleteSavingsGoal({
    required String userId,
    required String goalId,
  });

  Future<RecurringTransaction> saveRecurring(RecurringTransaction recurring);

  Future<RecurringTransaction?> getRecurring({
    required String userId,
    required String recurringId,
  });

  Future<void> deleteRecurring({
    required String userId,
    required String recurringId,
  });

  Future<GroupFund> saveGroupFund(GroupFund fund);

  Future<GroupFund?> getGroupFund(String fundId);

  Future<GroupFundEntry> saveGroupFundEntry(GroupFundEntry entry);

  Future<GroupFundEntry?> getGroupFundEntry(String entryId);

  Future<BillSplit> saveBillSplit(BillSplit split);

  Future<DebtRecord> saveDebtRecord(DebtRecord debt);

  Future<DebtRecord?> getDebtRecord({
    required String userId,
    required String debtId,
  });

  Future<void> deleteDebtRecord({
    required String userId,
    required String debtId,
  });
}

class FinanceLocalDataSourceImpl implements FinanceLocalDataSource {
  final AppDatabase _appDatabase;
  final Uuid _uuid = const Uuid();

  FinanceLocalDataSourceImpl(this._appDatabase);

  @override
  Future<void> seedDemoIfNeeded({
    required String userId,
    String? userEmail,
    String? displayName,
  }) async {
    final isDemo = userId == 'demo-user-01' ||
        userEmail?.trim().toLowerCase() == 'demo@vku.udn.vn';
    if (!isDemo) return;

    final db = await _appDatabase.database;
    final count = Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM transactions_local WHERE user_id = ?',
            [userId],
          ),
        ) ??
        0;
    if (count > 0) return;

    final now = DateTime.now();
    final monthKey = FinanceCalculator.monthKeyFor(now);
    final player = (displayName?.trim().isNotEmpty ?? false)
        ? displayName!.trim()
        : 'Nguyễn An';

    Future<void> insertTx({
      required TransactionType type,
      required int amount,
      required String category,
      required String merchant,
      required String note,
      required int daysAgo,
      int? latencyMs,
      String? ocrRaw,
    }) async {
      final dt = now.subtract(Duration(days: daysAgo));
      await db.insert('transactions_local', {
        'id': _uuid.v4(),
        'user_id': userId,
        'type': type.storageValue,
        'amount': amount,
        'category': category,
        'note': note,
        'merchant_name': merchant,
        'receipt_image_url': null,
        'ocr_raw_text': ocrRaw,
        'ocr_latency_ms': latencyMs,
        'transaction_date': dt.toUtc().toIso8601String(),
        'updated_at': dt.toUtc().toIso8601String(),
      });
    }

    await insertTx(
      type: TransactionType.income,
      amount: 4500000,
      category: 'Thu nhập',
      merchant: 'Gia đình & Trợ cấp',
      note: 'Tiền sinh hoạt tháng ${now.month}',
      daysAgo: 8,
    );
    await insertTx(
      type: TransactionType.income,
      amount: 1500000,
      category: 'Thu nhập',
      merchant: 'Trợ giảng Flutter Lab',
      note: 'Thù lao hỗ trợ sinh viên năm 2',
      daysAgo: 4,
    );
    await insertTx(
      type: TransactionType.expense,
      amount: 1850000,
      category: 'Nhà trọ',
      merchant: 'Phòng trọ Khu K',
      note: 'Tiền trọ + điện nước tháng ${now.month}',
      daysAgo: 7,
    );
    await insertTx(
      type: TransactionType.expense,
      amount: 1280000,
      category: 'Ăn uống',
      merchant: 'Cơm sinh viên VKU',
      note: 'Ăn uống tuần đầu tháng',
      daysAgo: 5,
    );
    await insertTx(
      type: TransactionType.expense,
      amount: 650000,
      category: 'Di chuyển',
      merchant: 'Xe buýt & Xăng xe',
      note: 'Vé tháng và đổ xăng đi thực tập',
      daysAgo: 3,
    );
    await insertTx(
      type: TransactionType.expense,
      amount: 420000,
      category: 'Học phí',
      merchant: 'Nhà sách VKU',
      note: 'In tài liệu & giáo trình Flutter',
      daysAgo: 2,
    );
    await insertTx(
      type: TransactionType.expense,
      amount: 315000,
      category: 'Ăn uống',
      merchant: 'BẾP NHỎ SINH VIÊN',
      note: 'Ăn tối cùng nhóm đồ án (Quét OCR)',
      daysAgo: 1,
      latencyMs: 184,
      ocrRaw: 'BEP NHO SINH VIEN\nTong cong: 315.000 đ',
    );
    await insertTx(
      type: TransactionType.expense,
      amount: 195000,
      category: 'Giải trí',
      merchant: 'Highlands Coffee',
      note: 'Cà phê họp nhóm UI/UX',
      daysAgo: 0,
    );

    // 3 budgets: 1 near limit (>=80%), 1 over limit (>100%), 1 safe
    final budgets = [
      ('Ăn uống', 1800000), // 1,595,000 / 1,800,000 -> ~88.6% (near limit)
      ('Di chuyển', 500000), // 650,000 / 500,000 -> 130% (over limit)
      ('Giải trí', 600000), // 195,000 / 600,000 -> 32.5%
    ];
    for (final b in budgets) {
      await db.insert(
        'budgets_local',
        {
          'id': _uuid.v4(),
          'user_id': userId,
          'category': b.$1,
          'month_key': monthKey,
          'limit_amount': b.$2,
          'alert_enabled': 1,
          'alert_threshold_percent': 80,
          'updated_at': now.toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    // 2 savings goals
    final goal1TargetDate = DateTime(now.year, now.month + 4, 15);
    final goal2TargetDate = DateTime(now.year, now.month + 2, 1);
    await db.insert('savings_goals_local', {
      'id': _uuid.v4(),
      'user_id': userId,
      'title': 'Quỹ nâng cấp SSD Laptop đồ án',
      'target_amount': 2400000,
      'current_amount': 1100000,
      'target_date': FinanceCalculator.dateIsoFor(goal1TargetDate),
      'monthly_suggestion': FinanceCalculator.computeMonthlySavingsSuggestion(
        targetAmount: 2400000,
        currentAmount: 1100000,
        targetDate: goal1TargetDate,
        now: now,
      ),
      'updated_at': now.toUtc().toIso8601String(),
    });
    await db.insert('savings_goals_local', {
      'id': _uuid.v4(),
      'user_id': userId,
      'title': 'Dự phòng lệ phí thi TOEIC',
      'target_amount': 1500000,
      'current_amount': 900000,
      'target_date': FinanceCalculator.dateIsoFor(goal2TargetDate),
      'monthly_suggestion': FinanceCalculator.computeMonthlySavingsSuggestion(
        targetAmount: 1500000,
        currentAmount: 900000,
        targetDate: goal2TargetDate,
        now: now,
      ),
      'updated_at': now.toUtc().toIso8601String(),
    });

    // 2 recurring items
    await db.insert('recurring_transactions_local', {
      'id': _uuid.v4(),
      'user_id': userId,
      'title': 'Tiền thuê trọ hàng tháng',
      'type': 'expense',
      'amount': 1850000,
      'category': 'Nhà trọ',
      'frequency': 'monthly',
      'day_of_period': 5,
      'next_due_date':
          FinanceCalculator.dateIsoFor(DateTime(now.year, now.month + 1, 5)),
      'is_active': 1,
      'updated_at': now.toUtc().toIso8601String(),
    });
    await db.insert('recurring_transactions_local', {
      'id': _uuid.v4(),
      'user_id': userId,
      'title': 'Gói data 4G sinh viên',
      'type': 'expense',
      'amount': 90000,
      'category': 'Khác',
      'frequency': 'monthly',
      'day_of_period': 15,
      'next_due_date':
          FinanceCalculator.dateIsoFor(DateTime(now.year, now.month, 15)),
      'is_active': 1,
      'updated_at': now.toUtc().toIso8601String(),
    });

    // 1 group fund + entries
    final fundId = _uuid.v4();
    await db.insert('group_funds_local', {
      'id': fundId,
      'creator_id': userId,
      'group_name': 'Quỹ Nhóm Đồ Án CapGo',
      'balance': 420000,
      'member_names_json': jsonEncode([player, 'Quang Duy', 'Minh Khôi']),
      'updated_at': now.toUtc().toIso8601String(),
    });
    await db.insert('group_fund_entries_local', {
      'id': _uuid.v4(),
      'fund_id': fundId,
      'user_id': userId,
      'member_name': player,
      'entry_type': 'contribution',
      'amount': 200000,
      'description': 'Đóng quỹ đợt 1',
      'confirmed_count': 3,
      'created_at': now.subtract(const Duration(days: 3)).toUtc().toIso8601String(),
      'updated_at': now.subtract(const Duration(days: 3)).toUtc().toIso8601String(),
    });
    await db.insert('group_fund_entries_local', {
      'id': _uuid.v4(),
      'fund_id': fundId,
      'user_id': userId,
      'member_name': 'Quang Duy',
      'entry_type': 'contribution',
      'amount': 200000,
      'description': 'Đóng quỹ đợt 1',
      'confirmed_count': 3,
      'created_at': now.subtract(const Duration(days: 3)).toUtc().toIso8601String(),
      'updated_at': now.subtract(const Duration(days: 3)).toUtc().toIso8601String(),
    });
    await db.insert('group_fund_entries_local', {
      'id': _uuid.v4(),
      'fund_id': fundId,
      'user_id': userId,
      'member_name': 'Minh Khôi',
      'entry_type': 'contribution',
      'amount': 200000,
      'description': 'Đóng quỹ đợt 1',
      'confirmed_count': 2,
      'created_at': now.subtract(const Duration(days: 2)).toUtc().toIso8601String(),
      'updated_at': now.subtract(const Duration(days: 2)).toUtc().toIso8601String(),
    });
    await db.insert('group_fund_entries_local', {
      'id': _uuid.v4(),
      'fund_id': fundId,
      'user_id': userId,
      'member_name': player,
      'entry_type': 'expense',
      'amount': 180000,
      'description': 'In poster & nước uống họp sprint',
      'confirmed_count': 2,
      'created_at': now.subtract(const Duration(days: 1)).toUtc().toIso8601String(),
      'updated_at': now.subtract(const Duration(days: 1)).toUtc().toIso8601String(),
    });

    // 1 bill split + 2 debt records
    await db.insert('bill_splits_local', {
      'id': _uuid.v4(),
      'creator_id': userId,
      'title': 'Cơm gà họp sprint chiều T5',
      'total_amount': 240000,
      'split_mode': 'equal',
      'participants_json': jsonEncode([
        {'name': player, 'amount': 80000, 'percent': 33.3, 'is_paid': true},
        {'name': 'Quang Duy', 'amount': 80000, 'percent': 33.3, 'is_paid': false},
        {'name': 'Minh Khôi', 'amount': 80000, 'percent': 33.4, 'is_paid': false},
      ]),
      'created_at': now.subtract(const Duration(days: 1)).toUtc().toIso8601String(),
      'updated_at': now.subtract(const Duration(days: 1)).toUtc().toIso8601String(),
    });
    await db.insert('debt_records_local', {
      'id': _uuid.v4(),
      'user_id': userId,
      'counterparty_name': 'Quang Duy',
      'direction': 'receivable',
      'amount': 80000,
      'description': 'Chia hóa đơn: Cơm gà họp sprint chiều T5',
      'due_date': FinanceCalculator.dateIsoFor(now.add(const Duration(days: 3))),
      'is_settled': 0,
      'updated_at': now.toUtc().toIso8601String(),
    });
    await db.insert('debt_records_local', {
      'id': _uuid.v4(),
      'user_id': userId,
      'counterparty_name': 'Minh Khôi',
      'direction': 'payable',
      'amount': 45000,
      'description': 'Tiền photo tài liệu tuần trước',
      'due_date': FinanceCalculator.dateIsoFor(now.add(const Duration(days: 2))),
      'is_settled': 0,
      'updated_at': now.toUtc().toIso8601String(),
    });
  }

  @override
  Future<FinanceDashboardData> loadDashboard(String userId) async {
    final db = await _appDatabase.database;

    final txRows = await db.query(
      'transactions_local',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'transaction_date DESC',
    );
    final budgetRows = await db.query(
      'budgets_local',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    final savingsRows = await db.query(
      'savings_goals_local',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'target_date ASC',
    );
    final recurringRows = await db.query(
      'recurring_transactions_local',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'next_due_date ASC',
    );
    final fundRows = await db.query(
      'group_funds_local',
      where: 'creator_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    final fundIds = fundRows.map((r) => r['id'] as String).toList();
    final List<Map<String, Object?>> entryRows;
    if (fundIds.isEmpty) {
      entryRows = const [];
    } else {
      final placeholders = List.filled(fundIds.length, '?').join(',');
      entryRows = await db.query(
        'group_fund_entries_local',
        where: 'fund_id IN ($placeholders)',
        whereArgs: fundIds,
        orderBy: 'created_at DESC',
      );
    }
    final splitRows = await db.query(
      'bill_splits_local',
      where: 'creator_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    final debtRows = await db.query(
      'debt_records_local',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_settled ASC, updated_at DESC',
    );

    return FinanceDashboardData(
      transactions: txRows.map(_mapTransaction).toList(),
      budgets: budgetRows.map(_mapBudget).toList(),
      savingsGoals: savingsRows.map(_mapSavings).toList(),
      recurringTransactions: recurringRows.map(_mapRecurring).toList(),
      groupFunds: fundRows.map(_mapGroupFund).toList(),
      groupFundEntries: entryRows.map(_mapGroupFundEntry).toList(),
      billSplits: splitRows.map(_mapBillSplit).toList(),
      debtRecords: debtRows.map(_mapDebt).toList(),
    );
  }

  @override
  Future<FinanceTransaction> saveTransaction(FinanceTransaction tx) async {
    final db = await _appDatabase.database;
    await db.insert(
      'transactions_local',
      {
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
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return tx;
  }

  @override
  Future<void> deleteTransaction({
    required String userId,
    required String transactionId,
  }) async {
    final db = await _appDatabase.database;
    await db.delete(
      'transactions_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [transactionId, userId],
    );
  }

  @override
  Future<CategoryBudget> upsertBudget(CategoryBudget budget) async {
    final db = await _appDatabase.database;
    final existing = await db.query(
      'budgets_local',
      where: 'user_id = ? AND category = ? AND month_key = ?',
      whereArgs: [budget.userId, budget.category, budget.monthKey],
      limit: 1,
    );
    final resolvedId =
        existing.isNotEmpty ? existing.first['id'] as String : budget.id;
    final resolved = CategoryBudget(
      id: resolvedId,
      userId: budget.userId,
      category: budget.category,
      monthKey: budget.monthKey,
      limitAmount: budget.limitAmount,
      alertEnabled: budget.alertEnabled,
      alertThresholdPercent: budget.alertThresholdPercent,
      updatedAt: budget.updatedAt,
    );
    await db.insert(
      'budgets_local',
      {
        'id': resolved.id,
        'user_id': resolved.userId,
        'category': resolved.category,
        'month_key': resolved.monthKey,
        'limit_amount': resolved.limitAmount,
        'alert_enabled': resolved.alertEnabled ? 1 : 0,
        'alert_threshold_percent': resolved.alertThresholdPercent,
        'updated_at': resolved.updatedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return resolved;
  }

  @override
  Future<void> deleteBudget({
    required String userId,
    required String budgetId,
  }) async {
    final db = await _appDatabase.database;
    await db.delete(
      'budgets_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [budgetId, userId],
    );
  }

  @override
  Future<SavingsGoal> saveSavingsGoal(SavingsGoal goal) async {
    final db = await _appDatabase.database;
    await db.insert(
      'savings_goals_local',
      {
        'id': goal.id,
        'user_id': goal.userId,
        'title': goal.title,
        'target_amount': goal.targetAmount,
        'current_amount': goal.currentAmount,
        'target_date': FinanceCalculator.dateIsoFor(goal.targetDate),
        'monthly_suggestion': goal.monthlySuggestion,
        'updated_at': goal.updatedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return goal;
  }

  @override
  Future<SavingsGoal?> getSavingsGoal({
    required String userId,
    required String goalId,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'savings_goals_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [goalId, userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapSavings(rows.first);
  }

  @override
  Future<void> deleteSavingsGoal({
    required String userId,
    required String goalId,
  }) async {
    final db = await _appDatabase.database;
    await db.delete(
      'savings_goals_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [goalId, userId],
    );
  }

  @override
  Future<RecurringTransaction> saveRecurring(
    RecurringTransaction recurring,
  ) async {
    final db = await _appDatabase.database;
    await db.insert(
      'recurring_transactions_local',
      {
        'id': recurring.id,
        'user_id': recurring.userId,
        'title': recurring.title,
        'type': recurring.type.storageValue,
        'amount': recurring.amount,
        'category': recurring.category,
        'frequency': recurring.frequency,
        'day_of_period': recurring.dayOfPeriod,
        'next_due_date': FinanceCalculator.dateIsoFor(recurring.nextDueDate),
        'is_active': recurring.isActive ? 1 : 0,
        'updated_at': recurring.updatedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return recurring;
  }

  @override
  Future<RecurringTransaction?> getRecurring({
    required String userId,
    required String recurringId,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'recurring_transactions_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [recurringId, userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapRecurring(rows.first);
  }

  @override
  Future<void> deleteRecurring({
    required String userId,
    required String recurringId,
  }) async {
    final db = await _appDatabase.database;
    await db.delete(
      'recurring_transactions_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [recurringId, userId],
    );
  }

  @override
  Future<GroupFund> saveGroupFund(GroupFund fund) async {
    final db = await _appDatabase.database;
    await db.insert(
      'group_funds_local',
      {
        'id': fund.id,
        'creator_id': fund.creatorId,
        'group_name': fund.groupName,
        'balance': fund.balance,
        'member_names_json': jsonEncode(fund.memberNames),
        'updated_at': fund.updatedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return fund;
  }

  @override
  Future<GroupFund?> getGroupFund(String fundId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'group_funds_local',
      where: 'id = ?',
      whereArgs: [fundId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapGroupFund(rows.first);
  }

  @override
  Future<GroupFundEntry> saveGroupFundEntry(GroupFundEntry entry) async {
    final db = await _appDatabase.database;
    await db.insert(
      'group_fund_entries_local',
      {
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
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return entry;
  }

  @override
  Future<GroupFundEntry?> getGroupFundEntry(String entryId) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'group_fund_entries_local',
      where: 'id = ?',
      whereArgs: [entryId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapGroupFundEntry(rows.first);
  }

  @override
  Future<BillSplit> saveBillSplit(BillSplit split) async {
    final db = await _appDatabase.database;
    await db.insert(
      'bill_splits_local',
      {
        'id': split.id,
        'creator_id': split.creatorId,
        'title': split.title,
        'total_amount': split.totalAmount,
        'split_mode': split.splitMode,
        'participants_json':
            jsonEncode(split.participants.map((p) => p.toJson()).toList()),
        'created_at': split.createdAt.toUtc().toIso8601String(),
        'updated_at': split.updatedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return split;
  }

  @override
  Future<DebtRecord> saveDebtRecord(DebtRecord debt) async {
    final db = await _appDatabase.database;
    await db.insert(
      'debt_records_local',
      {
        'id': debt.id,
        'user_id': debt.userId,
        'counterparty_name': debt.counterpartyName,
        'direction': debt.direction,
        'amount': debt.amount,
        'description': debt.description,
        'due_date': debt.dueDate == null
            ? null
            : FinanceCalculator.dateIsoFor(debt.dueDate!),
        'is_settled': debt.isSettled ? 1 : 0,
        'updated_at': debt.updatedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return debt;
  }

  @override
  Future<DebtRecord?> getDebtRecord({
    required String userId,
    required String debtId,
  }) async {
    final db = await _appDatabase.database;
    final rows = await db.query(
      'debt_records_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [debtId, userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _mapDebt(rows.first);
  }

  @override
  Future<void> deleteDebtRecord({
    required String userId,
    required String debtId,
  }) async {
    final db = await _appDatabase.database;
    await db.delete(
      'debt_records_local',
      where: 'id = ? AND user_id = ?',
      whereArgs: [debtId, userId],
    );
  }

  FinanceTransaction _mapTransaction(Map<String, Object?> row) {
    return FinanceTransaction(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      type: TransactionType.fromStorage(row['type']),
      amount: (row['amount'] as num).toInt(),
      category: row['category'] as String,
      note: row['note'] as String? ?? '',
      merchantName: row['merchant_name'] as String? ?? '',
      receiptImageUrl: row['receipt_image_url'] as String?,
      ocrRawText: row['ocr_raw_text'] as String?,
      ocrLatencyMs: (row['ocr_latency_ms'] as num?)?.toInt(),
      transactionDate: DateTime.parse(row['transaction_date'] as String).toLocal(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  CategoryBudget _mapBudget(Map<String, Object?> row) {
    return CategoryBudget(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      category: row['category'] as String,
      monthKey: row['month_key'] as String,
      limitAmount: (row['limit_amount'] as num).toInt(),
      alertEnabled: (row['alert_enabled'] as num? ?? 1) == 1,
      alertThresholdPercent:
          (row['alert_threshold_percent'] as num? ?? 80).toInt(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  SavingsGoal _mapSavings(Map<String, Object?> row) {
    return SavingsGoal(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      title: row['title'] as String,
      targetAmount: (row['target_amount'] as num).toInt(),
      currentAmount: (row['current_amount'] as num).toInt(),
      targetDate: DateTime.parse(row['target_date'] as String),
      monthlySuggestion: (row['monthly_suggestion'] as num? ?? 0).toInt(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  RecurringTransaction _mapRecurring(Map<String, Object?> row) {
    return RecurringTransaction(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      title: row['title'] as String,
      type: TransactionType.fromStorage(row['type']),
      amount: (row['amount'] as num).toInt(),
      category: row['category'] as String,
      frequency: row['frequency'] as String,
      dayOfPeriod: (row['day_of_period'] as num? ?? 1).toInt(),
      nextDueDate: DateTime.parse(row['next_due_date'] as String),
      isActive: (row['is_active'] as num? ?? 1) == 1,
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  GroupFund _mapGroupFund(Map<String, Object?> row) {
    final decoded = jsonDecode(row['member_names_json'] as String? ?? '[]')
        as List<dynamic>;
    return GroupFund(
      id: row['id'] as String,
      creatorId: row['creator_id'] as String,
      groupName: row['group_name'] as String,
      balance: (row['balance'] as num? ?? 0).toInt(),
      memberNames: decoded.map((e) => e.toString()).toList(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  GroupFundEntry _mapGroupFundEntry(Map<String, Object?> row) {
    return GroupFundEntry(
      id: row['id'] as String,
      fundId: row['fund_id'] as String,
      userId: row['user_id'] as String,
      memberName: row['member_name'] as String,
      entryType: row['entry_type'] as String,
      amount: (row['amount'] as num).toInt(),
      description: row['description'] as String,
      confirmedCount: (row['confirmed_count'] as num? ?? 1).toInt(),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  BillSplit _mapBillSplit(Map<String, Object?> row) {
    final decoded = jsonDecode(row['participants_json'] as String? ?? '[]')
        as List<dynamic>;
    return BillSplit(
      id: row['id'] as String,
      creatorId: row['creator_id'] as String,
      title: row['title'] as String,
      totalAmount: (row['total_amount'] as num).toInt(),
      splitMode: row['split_mode'] as String,
      participants: decoded
          .map((e) => BillSplitParticipant.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }

  DebtRecord _mapDebt(Map<String, Object?> row) {
    final dueRaw = row['due_date'] as String?;
    return DebtRecord(
      id: row['id'] as String,
      userId: row['user_id'] as String,
      counterpartyName: row['counterparty_name'] as String,
      direction: row['direction'] as String,
      amount: (row['amount'] as num).toInt(),
      description: row['description'] as String,
      dueDate: dueRaw == null ? null : DateTime.parse(dueRaw),
      isSettled: (row['is_settled'] as num? ?? 0) == 1,
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }
}
