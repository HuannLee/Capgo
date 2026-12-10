import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/finance_entities.dart';

abstract class FinanceRepository {
  Future<Either<Failure, FinanceDashboardData>> loadDashboard({
    required String userId,
    String? userEmail,
    String? displayName,
  });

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
  });

  Future<Either<Failure, Unit>> deleteTransaction({
    required String userId,
    required String transactionId,
  });

  Future<Either<Failure, CategoryBudget>> upsertBudget({
    required String userId,
    required String category,
    required String monthKey,
    required int limitAmount,
    bool alertEnabled = true,
    int alertThresholdPercent = 80,
  });

  Future<Either<Failure, Unit>> deleteBudget({
    required String userId,
    required String budgetId,
  });

  Future<Either<Failure, SavingsGoal>> createSavingsGoal({
    required String userId,
    required String title,
    required int targetAmount,
    int currentAmount = 0,
    required DateTime targetDate,
  });

  Future<Either<Failure, SavingsGoal>> contributeSavingsGoal({
    required String userId,
    required String goalId,
    required int addAmount,
  });

  Future<Either<Failure, Unit>> deleteSavingsGoal({
    required String userId,
    required String goalId,
  });

  Future<Either<Failure, RecurringTransaction>> createRecurring({
    required String userId,
    required String title,
    required TransactionType type,
    required int amount,
    required String category,
    required String frequency,
    required int dayOfPeriod,
    required DateTime nextDueDate,
  });

  Future<Either<Failure, RecurringTransaction>> toggleRecurringActive({
    required String userId,
    required String recurringId,
    required bool isActive,
  });

  Future<Either<Failure, RecurringTransaction>> recordRecurringOccurrence({
    required String userId,
    required String recurringId,
  });

  Future<Either<Failure, Unit>> deleteRecurring({
    required String userId,
    required String recurringId,
  });

  Future<Either<Failure, GroupFund>> createGroupFund({
    required String creatorId,
    required String groupName,
    required List<String> memberNames,
  });

  Future<Either<Failure, GroupFundEntry>> addGroupFundEntry({
    required String fundId,
    required String userId,
    required String memberName,
    required String entryType,
    required int amount,
    required String description,
  });

  Future<Either<Failure, GroupFundEntry>> confirmGroupFundEntry({
    required String entryId,
  });

  Future<Either<Failure, BillSplit>> createBillSplit({
    required String creatorId,
    required String title,
    required int totalAmount,
    required String splitMode,
    required List<BillSplitParticipant> participants,
  });

  Future<Either<Failure, DebtRecord>> addDebtRecord({
    required String userId,
    required String counterpartyName,
    required String direction,
    required int amount,
    required String description,
    DateTime? dueDate,
  });

  Future<Either<Failure, DebtRecord>> toggleDebtSettled({
    required String userId,
    required String debtId,
    required bool isSettled,
  });

  Future<Either<Failure, Unit>> deleteDebtRecord({
    required String userId,
    required String debtId,
  });
}
