import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';
import '../controllers/finance_controller.dart';

/// Màn hình 06.13 - 06.15, 06.17: Quỹ chung nhóm, Chia hóa đơn & Đối soát công nợ.
class FinanceGroupScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const FinanceGroupScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<FinanceGroupScreen> createState() => _FinanceGroupScreenState();
}

class _FinanceGroupScreenState extends ConsumerState<FinanceGroupScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _debtFilter = 'all'; // all | payable | receivable

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showCreateFundDialog() async {
    final nameCtrl = TextEditingController();
    final membersCtrl = TextEditingController(text: 'Tôi, Quang Duy, Minh Khôi');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tạo quỹ chung nhóm'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Tên quỹ nhóm *',
                hintText: 'Ví dụ: Quỹ lớp 23GITB',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: membersCtrl,
              decoration: const InputDecoration(
                labelText: 'Thành viên (cách nhau dấu phẩy)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              final members = membersCtrl.text
                  .split(',')
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              final err = await ref
                  .read(financeControllerProvider.notifier)
                  .createGroupFund(
                    groupName: nameCtrl.text.trim(),
                    memberNames: members,
                  );
              if (!ctx.mounted) return;
              if (err != null) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  SnackBar(content: Text(err)),
                );
                return;
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Tạo quỹ'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    membersCtrl.dispose();
  }

  Future<void> _showAddFundEntrySheet(GroupFund fund) async {
    final memberCtrl = TextEditingController(
      text: fund.memberNames.isNotEmpty ? fund.memberNames.first : '',
    );
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var entryType = 'contribution';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ghi nhận: ${fund.groupName}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'contribution',
                      label: Text('Đóng quỹ'),
                    ),
                    ButtonSegment(
                      value: 'expense',
                      label: Text('Chi từ quỹ'),
                    ),
                  ],
                  selected: {entryType},
                  onSelectionChanged: (s) =>
                      setModalState(() => entryType = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: memberCtrl,
                  decoration: const InputDecoration(labelText: 'Thành viên *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số tiền (VND) *',
                    suffixText: 'đ',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Nội dung'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final digits =
                        amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                    final amount = int.tryParse(digits) ?? 0;
                    final err = await ref
                        .read(financeControllerProvider.notifier)
                        .addGroupFundEntry(
                          fundId: fund.id,
                          memberName: memberCtrl.text.trim(),
                          entryType: entryType,
                          amount: amount,
                          description: descCtrl.text.trim(),
                        );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(err)),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Lưu ghi nhận quỹ'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    memberCtrl.dispose();
    amountCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _showCreateBillSplitSheet() async {
    final titleCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    final namesCtrl = TextEditingController(text: 'Tôi, Quang Duy, Minh Khôi');
    final customCtrl = TextEditingController();
    var mode = 'equal';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chia hóa đơn nhóm',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Hệ thống sẽ tự sinh công nợ cần thu cho các thành viên chưa thanh toán.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tên hóa đơn *',
                      hintText: 'Ví dụ: Tiền trà sữa họp sprint',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: totalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Tổng hóa đơn (VND) *',
                      suffixText: 'đ',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'equal', label: Text('Chia đều')),
                      ButtonSegment(value: 'amount', label: Text('Theo tiền')),
                      ButtonSegment(value: 'percent', label: Text('Theo %')),
                    ],
                    selected: {mode},
                    onSelectionChanged: (s) =>
                        setModalState(() => mode = s.first),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: namesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Danh sách người tham gia (người đầu đã trả)',
                      hintText: 'Ví dụ: Tôi, Quang Duy, Minh Khôi',
                    ),
                  ),
                  if (mode != 'equal') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: customCtrl,
                      decoration: InputDecoration(
                        labelText: mode == 'amount'
                            ? 'Số tiền từng người (cách nhau dấu phẩy)'
                            : 'Tỷ lệ % từng người (cách nhau dấu phẩy)',
                        hintText: mode == 'amount'
                            ? 'Ví dụ: 100000, 80000, 60000'
                            : 'Ví dụ: 40, 30, 30',
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () async {
                      final totalDigits =
                          totalCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                      final total = int.tryParse(totalDigits) ?? 0;
                      final names = namesCtrl.text
                          .split(',')
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty)
                          .toList();

                      List<int>? customAmounts;
                      List<double>? customPercents;
                      if (mode == 'amount') {
                        customAmounts = customCtrl.text
                            .split(',')
                            .map((e) =>
                                int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')) ??
                                -1)
                            .toList();
                      } else if (mode == 'percent') {
                        customPercents = customCtrl.text
                            .split(',')
                            .map((e) => double.tryParse(e.trim()) ?? -1)
                            .toList();
                      }

                      final err = await ref
                          .read(financeControllerProvider.notifier)
                          .createBillSplit(
                            title: titleCtrl.text.trim(),
                            totalAmount: total,
                            splitMode: mode,
                            names: names,
                            customAmounts: customAmounts,
                            customPercents: customPercents,
                          );
                      if (!ctx.mounted) return;
                      if (err != null) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(err)),
                        );
                        return;
                      }
                      Navigator.of(ctx).pop();
                    },
                    child: const Text('Chia hóa đơn & tạo công nợ'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    totalCtrl.dispose();
    namesCtrl.dispose();
    customCtrl.dispose();
  }

  Future<void> _showAddDebtSheet() async {
    final nameCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var direction = 'receivable';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thêm ghi nhận công nợ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'receivable', label: Text('Cần thu')),
                    ButtonSegment(value: 'payable', label: Text('Cần trả')),
                  ],
                  selected: {direction},
                  onSelectionChanged: (s) =>
                      setModalState(() => direction = s.first),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Tên bạn bè *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số tiền (VND) *',
                    suffixText: 'đ',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Lý do'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    final digits =
                        amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
                    final amount = int.tryParse(digits) ?? 0;
                    final err = await ref
                        .read(financeControllerProvider.notifier)
                        .addDebtRecord(
                          counterpartyName: nameCtrl.text.trim(),
                          direction: direction,
                          amount: amount,
                          description: descCtrl.text.trim(),
                        );
                    if (!ctx.mounted) return;
                    if (err != null) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(err)),
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Lưu công nợ'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    amountCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final data = ref.watch(financeControllerProvider).dashboard;
    final funds = data.groupFunds;
    final entries = data.groupFundEntries;
    final splits = data.billSplits;
    final debts = data.debtRecords.where((d) {
      if (_debtFilter == 'all') return true;
      return d.direction == _debtFilter;
    }).toList();

    final totalReceivable = data.debtRecords
        .where((d) => !d.isSettled && d.direction == 'receivable')
        .fold<int>(0, (s, d) => s + d.amount);
    final totalPayable = data.debtRecords
        .where((d) => !d.isSettled && d.direction == 'payable')
        .fold<int>(0, (s, d) => s + d.amount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài chính nhóm'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Quỹ chung'),
            Tab(text: 'Chia hóa đơn'),
            Tab(text: 'Công nợ'),
          ],
        ),
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _tabController,
        builder: (_, _) {
          final idx = _tabController.index;
          return FloatingActionButton.extended(
            backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
            foregroundColor: isDark ? AppColors.darkBgMain : Colors.white,
            onPressed: () {
              if (idx == 0) {
                _showCreateFundDialog();
              } else if (idx == 1) {
                _showCreateBillSplitSheet();
              } else {
                _showAddDebtSheet();
              }
            },
            icon: const Icon(Icons.add),
            label: Text(
              idx == 0
                  ? 'Tạo quỹ'
                  : (idx == 1 ? 'Chia hóa đơn' : 'Thêm công nợ'),
            ),
          );
        },
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Quỹ chung nhóm
          funds.isEmpty
              ? EmptyStateView(
                  icon: Icons.groups_outlined,
                  title: 'Chưa có quỹ chung nhóm',
                  subtitle:
                      'Tạo quỹ lớp hoặc quỹ nhóm đồ án để theo dõi đóng góp và chi tiêu minh bạch.',
                  actionLabel: 'Tạo quỹ nhóm',
                  onAction: _showCreateFundDialog,
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    for (final fund in funds) ...[
                      PaperCard(
                        backgroundColor:
                            isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    fund.groupName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => _showAddFundEntrySheet(fund),
                                  icon: const Icon(Icons.add_circle_outline,
                                      size: 18),
                                  label: const Text('Ghi thu/chi'),
                                ),
                              ],
                            ),
                            Text(
                              'Số dư quỹ: ${FinanceCalculator.formatVnd(fund.balance)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Thành viên: ${fund.memberNames.join(', ')}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppColors.darkTextSecondary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final e
                          in entries.where((x) => x.fundId == fund.id)) ...[
                        PaperCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                e.entryType == 'contribution'
                                    ? Icons.arrow_downward_rounded
                                    : Icons.arrow_upward_rounded,
                                color: e.entryType == 'contribution'
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${e.memberName} · ${e.description}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      'Đã xác nhận: ${e.confirmedCount} lượt',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${e.entryType == 'contribution' ? '+' : '−'}${FinanceCalculator.formatVnd(e.amount)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: e.entryType == 'contribution'
                                          ? AppColors.success
                                          : AppColors.danger,
                                    ),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                    ),
                                    onPressed: () => ref
                                        .read(
                                            financeControllerProvider.notifier)
                                        .confirmGroupFundEntry(e.id),
                                    child: const Text('Xác nhận +1',
                                        style: TextStyle(fontSize: 11)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ],
                ),

          // Tab 2: Chia hóa đơn
          splits.isEmpty
              ? EmptyStateView(
                  icon: Icons.call_split_rounded,
                  title: 'Chưa có hóa đơn chia nhóm',
                  subtitle:
                      'Hỗ trợ chia đều, chia theo số tiền hoặc theo % và tự động ghi công nợ.',
                  actionLabel: 'Chia hóa đơn mới',
                  onAction: _showCreateBillSplitSheet,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: splits.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final s = splits[i];
                    final modeLabel = switch (s.splitMode) {
                      'amount' => 'Theo số tiền',
                      'percent' => 'Theo %',
                      _ => 'Chia đều',
                    };
                    return PaperCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  s.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                FinanceCalculator.formatVnd(s.totalAmount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Chế độ: $modeLabel · ${s.participants.length} người',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const Divider(height: 16),
                          for (final p in s.participants)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Icon(
                                    p.isPaid
                                        ? Icons.check_circle
                                        : Icons.schedule,
                                    size: 16,
                                    color: p.isPaid
                                        ? AppColors.success
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(child: Text(p.name)),
                                  Text(
                                    '${p.percent.toStringAsFixed(1)}% · ${FinanceCalculator.formatVnd(p.amount)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),

          // Tab 3: Đối soát công nợ
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Row(
                children: [
                  Expanded(
                    child: PaperCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Cần thu về', style: TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            FinanceCalculator.formatVnd(totalReceivable),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PaperCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Cần trả bạn', style: TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            FinanceCalculator.formatVnd(totalPayable),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'all', label: Text('Tất cả')),
                  ButtonSegment(value: 'receivable', label: Text('Cần thu')),
                  ButtonSegment(value: 'payable', label: Text('Cần trả')),
                ],
                selected: {_debtFilter},
                onSelectionChanged: (s) => setState(() => _debtFilter = s.first),
              ),
              const SizedBox(height: 12),
              if (debts.isEmpty)
                PaperCard(
                  child: EmptyStateView(
                    icon: Icons.handshake_outlined,
                    title: 'Chưa có công nợ nào',
                    subtitle:
                        'Khi chia hóa đơn nhóm hoặc thêm tay, danh sách công nợ sẽ hiển thị tại đây.',
                    actionLabel: 'Thêm công nợ',
                    onAction: _showAddDebtSheet,
                  ),
                )
              else
                for (final d in debts) ...[
                  PaperCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                d.counterpartyName,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  decoration: d.isSettled
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                            Text(
                              FinanceCalculator.formatVnd(d.amount),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: d.direction == 'receivable'
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${d.direction == 'receivable' ? 'Cần thu' : 'Cần trả'} · ${d.description}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (!d.isSettled && d.direction == 'receivable')
                              TextButton.icon(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Đã gửi nhắc thanh toán ${FinanceCalculator.formatVnd(d.amount)} tới ${d.counterpartyName}.',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                    Icons.notifications_active_outlined,
                                    size: 16),
                                label: const Text('Nhắc nhở'),
                              ),
                            TextButton.icon(
                              onPressed: () => ref
                                  .read(financeControllerProvider.notifier)
                                  .toggleDebtSettled(
                                    debtId: d.id,
                                    isSettled: !d.isSettled,
                                  ),
                              icon: Icon(
                                d.isSettled
                                    ? Icons.undo_rounded
                                    : Icons.check_circle_outline,
                                size: 16,
                              ),
                              label: Text(
                                d.isSettled ? 'Mở lại' : 'Đã thanh toán',
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => ref
                                  .read(financeControllerProvider.notifier)
                                  .deleteDebtRecord(d.id),
                              icon: const Icon(Icons.delete_outline, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ],
      ),
    );
  }
}
