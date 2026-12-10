import 'package:equatable/equatable.dart';

enum TransactionType {
  expense,
  income;

  String get storageValue => name;

  static TransactionType fromStorage(Object? raw) {
    if (raw == 'income') return TransactionType.income;
    return TransactionType.expense;
  }
}

enum FinanceReportPeriod { week, month, semester }

abstract final class FinanceCategories {
  static const List<String> expense = [
    'Ăn uống',
    'Nhà trọ',
    'Học phí',
    'Giải trí',
    'Di chuyển',
    'Mua sắm',
    'Sức khỏe',
    'Khác',
  ];

  static const List<String> income = [
    'Thu nhập',
    'Khác',
  ];

  static const List<String> all = [
    'Ăn uống',
    'Nhà trọ',
    'Học phí',
    'Giải trí',
    'Di chuyển',
    'Mua sắm',
    'Sức khỏe',
    'Thu nhập',
    'Khác',
  ];
}

class FinanceTransaction extends Equatable {
  final String id;
  final String userId;
  final TransactionType type;
  final int amount;
  final String category;
  final String note;
  final String merchantName;
  final String? receiptImageUrl;
  final String? ocrRawText;
  final int? ocrLatencyMs;
  final DateTime transactionDate;
  final DateTime updatedAt;

  const FinanceTransaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.category,
    this.note = '',
    this.merchantName = '',
    this.receiptImageUrl,
    this.ocrRawText,
    this.ocrLatencyMs,
    required this.transactionDate,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        type,
        amount,
        category,
        note,
        merchantName,
        receiptImageUrl,
        ocrRawText,
        ocrLatencyMs,
        transactionDate,
        updatedAt,
      ];
}

class CategoryBudget extends Equatable {
  final String id;
  final String userId;
  final String category;
  final String monthKey;
  final int limitAmount;
  final bool alertEnabled;
  final int alertThresholdPercent;
  final DateTime updatedAt;

  const CategoryBudget({
    required this.id,
    required this.userId,
    required this.category,
    required this.monthKey,
    required this.limitAmount,
    this.alertEnabled = true,
    this.alertThresholdPercent = 80,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        category,
        monthKey,
        limitAmount,
        alertEnabled,
        alertThresholdPercent,
        updatedAt,
      ];
}

class BudgetStatus extends Equatable {
  final CategoryBudget budget;
  final int spentAmount;
  final double spentPercent;
  final bool isNearLimit;
  final bool isOverLimit;

  const BudgetStatus({
    required this.budget,
    required this.spentAmount,
    required this.spentPercent,
    required this.isNearLimit,
    required this.isOverLimit,
  });

  int get remainingAmount => budget.limitAmount - spentAmount;

  @override
  List<Object?> get props => [
        budget,
        spentAmount,
        spentPercent,
        isNearLimit,
        isOverLimit,
      ];
}

class SavingsGoal extends Equatable {
  final String id;
  final String userId;
  final String title;
  final int targetAmount;
  final int currentAmount;
  final DateTime targetDate;
  final int monthlySuggestion;
  final DateTime updatedAt;

  const SavingsGoal({
    required this.id,
    required this.userId,
    required this.title,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    required this.monthlySuggestion,
    required this.updatedAt,
  });

  double get progress =>
      targetAmount <= 0 ? 0 : (currentAmount / targetAmount).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        targetAmount,
        currentAmount,
        targetDate,
        monthlySuggestion,
        updatedAt,
      ];
}

class RecurringTransaction extends Equatable {
  final String id;
  final String userId;
  final String title;
  final TransactionType type;
  final int amount;
  final String category;
  final String frequency; // 'weekly' | 'monthly'
  final int dayOfPeriod;
  final DateTime nextDueDate;
  final bool isActive;
  final DateTime updatedAt;

  const RecurringTransaction({
    required this.id,
    required this.userId,
    required this.title,
    required this.type,
    required this.amount,
    required this.category,
    required this.frequency,
    required this.dayOfPeriod,
    required this.nextDueDate,
    required this.isActive,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        title,
        type,
        amount,
        category,
        frequency,
        dayOfPeriod,
        nextDueDate,
        isActive,
        updatedAt,
      ];
}

class GroupFund extends Equatable {
  final String id;
  final String creatorId;
  final String groupName;
  final int balance;
  final List<String> memberNames;
  final DateTime updatedAt;

  const GroupFund({
    required this.id,
    required this.creatorId,
    required this.groupName,
    required this.balance,
    required this.memberNames,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        creatorId,
        groupName,
        balance,
        memberNames,
        updatedAt,
      ];
}

class GroupFundEntry extends Equatable {
  final String id;
  final String fundId;
  final String userId;
  final String memberName;
  final String entryType; // 'contribution' | 'expense'
  final int amount;
  final String description;
  final int confirmedCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  const GroupFundEntry({
    required this.id,
    required this.fundId,
    required this.userId,
    required this.memberName,
    required this.entryType,
    required this.amount,
    required this.description,
    required this.confirmedCount,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        fundId,
        userId,
        memberName,
        entryType,
        amount,
        description,
        confirmedCount,
        createdAt,
        updatedAt,
      ];
}

class BillSplitParticipant extends Equatable {
  final String name;
  final int amount;
  final double percent;
  final bool isPaid;

  const BillSplitParticipant({
    required this.name,
    required this.amount,
    required this.percent,
    this.isPaid = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'amount': amount,
        'percent': percent,
        'is_paid': isPaid,
      };

  factory BillSplitParticipant.fromJson(Map<String, dynamic> json) {
    return BillSplitParticipant(
      name: json['name'] as String? ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      percent: (json['percent'] as num?)?.toDouble() ?? 0,
      isPaid: json['is_paid'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [name, amount, percent, isPaid];
}

class BillSplit extends Equatable {
  final String id;
  final String creatorId;
  final String title;
  final int totalAmount;
  final String splitMode; // 'equal' | 'amount' | 'percent'
  final List<BillSplitParticipant> participants;
  final DateTime createdAt;
  final DateTime updatedAt;

  const BillSplit({
    required this.id,
    required this.creatorId,
    required this.title,
    required this.totalAmount,
    required this.splitMode,
    required this.participants,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        creatorId,
        title,
        totalAmount,
        splitMode,
        participants,
        createdAt,
        updatedAt,
      ];
}

class DebtRecord extends Equatable {
  final String id;
  final String userId;
  final String counterpartyName;
  final String direction; // 'payable' | 'receivable'
  final int amount;
  final String description;
  final DateTime? dueDate;
  final bool isSettled;
  final DateTime updatedAt;

  const DebtRecord({
    required this.id,
    required this.userId,
    required this.counterpartyName,
    required this.direction,
    required this.amount,
    required this.description,
    this.dueDate,
    this.isSettled = false,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        counterpartyName,
        direction,
        amount,
        description,
        dueDate,
        isSettled,
        updatedAt,
      ];
}

class FinanceSummary extends Equatable {
  final int balance;
  final int totalIncome;
  final int totalExpense;

  const FinanceSummary({
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
  });

  @override
  List<Object?> get props => [balance, totalIncome, totalExpense];
}

class CategoryBreakdownItem extends Equatable {
  final String category;
  final int amount;
  final double ratio;

  const CategoryBreakdownItem({
    required this.category,
    required this.amount,
    required this.ratio,
  });

  @override
  List<Object?> get props => [category, amount, ratio];
}

class ReportPeriodBucket extends Equatable {
  final String label;
  final int income;
  final int expense;

  const ReportPeriodBucket({
    required this.label,
    required this.income,
    required this.expense,
  });

  @override
  List<Object?> get props => [label, income, expense];
}

class FinanceReportSnapshot extends Equatable {
  final FinanceReportPeriod period;
  final int totalIncome;
  final int totalExpense;
  final int previousIncome;
  final int previousExpense;
  final double? expenseDeltaPercent;
  final List<ReportPeriodBucket> buckets;
  final List<CategoryBreakdownItem> categoryBreakdown;

  const FinanceReportSnapshot({
    required this.period,
    required this.totalIncome,
    required this.totalExpense,
    required this.previousIncome,
    required this.previousExpense,
    required this.expenseDeltaPercent,
    required this.buckets,
    required this.categoryBreakdown,
  });

  @override
  List<Object?> get props => [
        period,
        totalIncome,
        totalExpense,
        previousIncome,
        previousExpense,
        expenseDeltaPercent,
        buckets,
        categoryBreakdown,
      ];
}

class FinanceDashboardData extends Equatable {
  final List<FinanceTransaction> transactions;
  final List<CategoryBudget> budgets;
  final List<SavingsGoal> savingsGoals;
  final List<RecurringTransaction> recurringTransactions;
  final List<GroupFund> groupFunds;
  final List<GroupFundEntry> groupFundEntries;
  final List<BillSplit> billSplits;
  final List<DebtRecord> debtRecords;

  const FinanceDashboardData({
    this.transactions = const [],
    this.budgets = const [],
    this.savingsGoals = const [],
    this.recurringTransactions = const [],
    this.groupFunds = const [],
    this.groupFundEntries = const [],
    this.billSplits = const [],
    this.debtRecords = const [],
  });

  @override
  List<Object?> get props => [
        transactions,
        budgets,
        savingsGoals,
        recurringTransactions,
        groupFunds,
        groupFundEntries,
        billSplits,
        debtRecords,
      ];
}
