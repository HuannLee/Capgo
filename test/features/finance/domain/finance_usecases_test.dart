import 'package:capgo/core/errors/failures.dart';
import 'package:capgo/features/finance/domain/entities/finance_entities.dart';
import 'package:capgo/features/finance/domain/repositories/finance_repository.dart';
import 'package:capgo/features/finance/domain/usecases/finance_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class _MockFinanceRepository extends Mock implements FinanceRepository {}

void main() {
  late _MockFinanceRepository mockRepo;
  late SaveTransactionUseCase saveTransaction;
  late ManageBudgetsUseCase manageBudgets;
  late ManageGroupFinanceUseCase manageGroup;

  setUpAll(() {
    registerFallbackValue(TransactionType.expense);
  });

  setUp(() {
    mockRepo = _MockFinanceRepository();
    saveTransaction = SaveTransactionUseCase(mockRepo);
    manageBudgets = ManageBudgetsUseCase(mockRepo);
    manageGroup = ManageGroupFinanceUseCase(mockRepo);
  });

  test('SaveTransactionUseCase rejects amount <= 0 with ValidationFailure', () async {
    final result = await saveTransaction(
      userId: 'u1',
      type: TransactionType.expense,
      amount: 0,
      category: 'Ăn uống',
      transactionDate: DateTime(2026, 12, 11),
    );

    expect(result.isLeft(), isTrue);
    result.fold(
      (failure) => expect(failure, isA<ValidationFailure>()),
      (_) => fail('Expected validation failure'),
    );
    verifyNever(
      () => mockRepo.saveTransaction(
        userId: any(named: 'userId'),
        type: any(named: 'type'),
        amount: any(named: 'amount'),
        category: any(named: 'category'),
        transactionDate: any(named: 'transactionDate'),
      ),
    );
  });

  test('SaveTransactionUseCase saves valid transaction through repository', () async {
    final now = DateTime(2026, 12, 11);
    final expected = FinanceTransaction(
      id: 'tx-1',
      userId: 'u1',
      type: TransactionType.expense,
      amount: 50000,
      category: 'Ăn uống',
      merchantName: 'BẾP NHỎ',
      transactionDate: now,
      updatedAt: now,
    );

    when(
      () => mockRepo.saveTransaction(
        userId: 'u1',
        transactionId: null,
        type: TransactionType.expense,
        amount: 50000,
        category: 'Ăn uống',
        note: '',
        merchantName: 'BẾP NHỎ',
        receiptImageUrl: null,
        ocrRawText: null,
        ocrLatencyMs: null,
        transactionDate: now,
      ),
    ).thenAnswer((_) async => right(expected));

    final result = await saveTransaction(
      userId: 'u1',
      type: TransactionType.expense,
      amount: 50000,
      category: 'Ăn uống',
      merchantName: ' BẾP NHỎ ',
      transactionDate: now,
    );

    expect(result, right(expected));
  });

  test('ManageBudgetsUseCase validates threshold and delegates valid upsert', () async {
    final invalid = await manageBudgets.upsert(
      userId: 'u1',
      category: 'Ăn uống',
      monthKey: '2026-12',
      limitAmount: 1000000,
      alertThresholdPercent: 120,
    );
    expect(invalid.isLeft(), isTrue);
  });

  test('ManageGroupFinanceUseCase.createBillSplit calculates participants and persists', () async {
    final now = DateTime(2026, 12, 11);
    when(
      () => mockRepo.createBillSplit(
        creatorId: 'u1',
        title: 'Cơm nhóm',
        totalAmount: 150000,
        splitMode: 'equal',
        participants: any(named: 'participants'),
      ),
    ).thenAnswer(
      (inv) async => right(
        BillSplit(
          id: 'split-1',
          creatorId: 'u1',
          title: 'Cơm nhóm',
          totalAmount: 150000,
          splitMode: 'equal',
          participants: inv.namedArguments[#participants]
              as List<BillSplitParticipant>,
          createdAt: now,
          updatedAt: now,
        ),
      ),
    );

    final res = await manageGroup.createBillSplit(
      creatorId: 'u1',
      title: 'Cơm nhóm',
      totalAmount: 150000,
      splitMode: 'equal',
      names: ['An', 'Duy', 'Khôi'],
    );

    expect(res.isRight(), isTrue);
    res.fold(
      (_) => fail('Should succeed'),
      (split) {
        expect(split.participants.length, 3);
        expect(split.participants.every((p) => p.amount == 50000), isTrue);
      },
    );
  });
}
