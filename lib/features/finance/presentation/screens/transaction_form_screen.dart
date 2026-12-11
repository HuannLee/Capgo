import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/paper_card.dart';
import '../../domain/entities/finance_entities.dart';
import '../../domain/services/finance_calculator.dart';
import '../controllers/finance_controller.dart';
import '../widgets/finance_charts.dart';

/// Màn hình 06.03 - 06.06: Thêm / Sửa / Xóa giao dịch + Quét OCR hóa đơn ML Kit.
class TransactionFormScreen extends ConsumerStatefulWidget {
  final String? transactionId;
  final bool autoOpenOcr;

  const TransactionFormScreen({
    super.key,
    this.transactionId,
    this.autoOpenOcr = false,
  });

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _amountCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _picker = ImagePicker();

  TransactionType _type = TransactionType.expense;
  String _category = FinanceCategories.expense.first;
  DateTime _date = DateTime.now();
  String? _receiptPath;
  String? _ocrRawText;
  int? _ocrLatencyMs;
  String? _validationError;
  bool _isSaving = false;
  bool _isScanning = false;
  bool _initialized = false;

  bool get _isEditing => widget.transactionId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hydrateExistingIfNeeded();
      if (widget.autoOpenOcr && !_isEditing) {
        _showOcrSourceSheet();
      }
    });
  }

  void _hydrateExistingIfNeeded() {
    if (_initialized || !_isEditing) return;
    final txs = ref.read(financeControllerProvider).dashboard.transactions;
    final existing = txs.where((t) => t.id == widget.transactionId).firstOrNull;
    if (existing == null) return;
    _initialized = true;
    setState(() {
      _type = existing.type;
      _category = existing.category;
      _amountCtrl.text = existing.amount.toString();
      _merchantCtrl.text = existing.merchantName;
      _noteCtrl.text = existing.note;
      _date = existing.transactionDate;
      _receiptPath = existing.receiptImageUrl;
      _ocrRawText = existing.ocrRawText;
      _ocrLatencyMs = existing.ocrLatencyMs;
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _merchantCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickReceiptImage(ImageSource source, {required bool runOcr}) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (file == null) return;

      if (!runOcr) {
        setState(() => _receiptPath = file.path);
        return;
      }

      setState(() {
        _isScanning = true;
        _receiptPath = file.path;
      });

      final scanResult = await ref
          .read(financeControllerProvider.notifier)
          .scanReceiptFile(file.path);

      if (!mounted) return;
      setState(() => _isScanning = false);
      _showOcrReviewSheet(scanResult);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScanning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể xử lý ảnh hóa đơn: $e')),
      );
    }
  }

  void _runSampleOcrDemo() {
    const sampleRaw = '''BẾP NHỎ SINH VIÊN VKU
Ngày: 11/12/2026
Cơm gà xối mỡ         35.000 đ
Trà tắc sinh viên     15.000 đ
Tổng thanh toán: 50.000 đ''';
    final scanResult = ref
        .read(financeControllerProvider.notifier)
        .parseSampleReceipt(sampleRaw);
    _showOcrReviewSheet(scanResult);
  }

  void _showOcrSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quét hóa đơn (On-Device ML Kit)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tự động trích xuất tổng tiền VND, ngày giao dịch và tên cửa hàng ngay trên thiết bị.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: AppColors.primary),
                title: const Text('Chụp ảnh hóa đơn bằng Camera'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickReceiptImage(ImageSource.camera, runOcr: true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.primary),
                title: const Text('Chọn ảnh hóa đơn từ Thư viện'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickReceiptImage(ImageSource.gallery, runOcr: true);
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.bolt_outlined, color: AppColors.success),
                title: const Text('Thử hóa đơn mẫu VKU (Demo nhanh)'),
                subtitle: const Text('Phù hợp khi test trên giả lập'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _runSampleOcrDemo();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOcrReviewSheet(OcrReceiptScanResult scanResult) {
    final parsed = scanResult.parsed;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.document_scanner_outlined,
                      color: AppColors.primary),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Kết quả nhận dạng hóa đơn',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.successSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${scanResult.latencyMs} ms · ${scanResult.blockCount} khối',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ReviewRow(
                      label: 'Cửa hàng:',
                      value: parsed.merchantName,
                    ),
                    const SizedBox(height: 6),
                    _ReviewRow(
                      label: 'Số tiền tách được:',
                      value: parsed.amountVnd > 0
                          ? FinanceCalculator.formatVnd(parsed.amountVnd)
                          : 'Chưa nhận diện được',
                    ),
                    const SizedBox(height: 6),
                    _ReviewRow(
                      label: 'Ngày trên hóa đơn:',
                      value: parsed.transactionDate != null
                          ? '${parsed.transactionDate!.day.toString().padLeft(2, '0')}/${parsed.transactionDate!.month.toString().padLeft(2, '0')}/${parsed.transactionDate!.year}'
                          : 'Dùng ngày hôm nay',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Văn bản thô trích xuất:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 130),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).brightness == Brightness.dark
                      ? AppColors.darkSurfaceElevated
                      : AppColors.bgSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    parsed.rawText.trim().isEmpty
                        ? '(Không đọc được chữ rõ nét từ ảnh)'
                        : parsed.rawText.trim(),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _type = TransactionType.expense;
                    if (parsed.amountVnd > 0) {
                      _amountCtrl.text = parsed.amountVnd.toString();
                    }
                    _merchantCtrl.text = parsed.merchantName;
                    if (parsed.transactionDate != null) {
                      _date = parsed.transactionDate!;
                    }
                    if (_noteCtrl.text.trim().isEmpty) {
                      _noteCtrl.text = 'Quét hóa đơn OCR (${scanResult.latencyMs}ms)';
                    }
                    _ocrRawText = parsed.rawText;
                    _ocrLatencyMs = scanResult.latencyMs;
                    _validationError = null;
                  });
                  Navigator.of(ctx).pop();
                },
                child: const Text('Áp dụng vào giao dịch'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2022),
      lastDate: DateTime(2032),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    final digits = _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(digits) ?? 0;
    if (amount <= 0) {
      setState(() {
        _validationError = 'Số tiền giao dịch phải lớn hơn 0 đ.';
      });
      return;
    }
    setState(() {
      _validationError = null;
      _isSaving = true;
    });

    final err = await ref
        .read(financeControllerProvider.notifier)
        .saveTransaction(
          transactionId: widget.transactionId,
          type: _type,
          amount: amount,
          category: _category,
          merchantName: _merchantCtrl.text.trim(),
          note: _noteCtrl.text.trim(),
          receiptImageUrl: _receiptPath,
          ocrRawText: _ocrRawText,
          ocrLatencyMs: _ocrLatencyMs,
          transactionDate: _date,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing ? 'Đã cập nhật giao dịch!' : 'Đã lưu giao dịch mới!',
        ),
      ),
    );
    context.pop();
  }

  Future<void> _confirmDelete() async {
    if (!_isEditing) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa giao dịch này?'),
        content: const Text(
          'Giao dịch sẽ bị xóa khỏi thiết bị và đồng bộ xóa lên máy chủ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Xóa',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final err = await ref
        .read(financeControllerProvider.notifier)
        .deleteTransaction(widget.transactionId!);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categories = _type == TransactionType.expense
        ? FinanceCategories.expense
        : FinanceCategories.income;
    if (!categories.contains(_category)) {
      _category = categories.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Chi tiết giao dịch' : 'Thêm giao dịch'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Xóa giao dịch',
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          PaperCard(
            backgroundColor:
                isDark ? AppColors.darkSurfaceElevated : AppColors.bgWarm,
            onTap: _isScanning ? null : _showOcrSourceSheet,
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      isDark ? AppColors.darkPrimary : AppColors.primary,
                  foregroundColor: isDark ? AppColors.darkBgMain : Colors.white,
                  child: _isScanning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.document_scanner_outlined),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quét hóa đơn tự động (ML Kit OCR)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Chụp hoặc chọn ảnh để tách VND & ngày offline',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SegmentedButton<TransactionType>(
            segments: const [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text('Khoản chi'),
                icon: Icon(Icons.arrow_upward_rounded),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text('Khoản thu'),
                icon: Icon(Icons.arrow_downward_rounded),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (sel) {
              setState(() {
                _type = sel.first;
                _category = _type == TransactionType.expense
                    ? FinanceCategories.expense.first
                    : FinanceCategories.income.first;
              });
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              labelText: 'Số tiền (VND) *',
              hintText: 'Ví dụ: 50000',
              suffixText: 'đ',
              errorText: _validationError,
            ),
            onChanged: (_) {
              if (_validationError != null) {
                setState(() => _validationError = null);
              }
            },
          ),
          const SizedBox(height: 14),
          const Text(
            'Danh mục',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: categories.map((cat) {
              final selected = cat == _category;
              return ChoiceChip(
                avatar: Icon(
                  FinanceCategoryStyle.iconFor(cat),
                  size: 16,
                  color: selected
                      ? (isDark ? AppColors.darkBgMain : Colors.white)
                      : AppColors.primary,
                ),
                label: Text(cat),
                selected: selected,
                selectedColor:
                    isDark ? AppColors.darkPrimary : AppColors.primary,
                labelStyle: TextStyle(
                  color: selected
                      ? (isDark ? AppColors.darkBgMain : Colors.white)
                      : null,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
                onSelected: (_) => setState(() => _category = cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _merchantCtrl,
            decoration: const InputDecoration(
              labelText: 'Cửa hàng / Nguồn thu',
              hintText: 'Ví dụ: BẾP NHỎ SINH VIÊN',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Ghi chú',
              hintText: 'Ăn trưa, đóng tiền trọ, mua sách...',
            ),
          ),
          const SizedBox(height: 12),
          PaperCard(
            onTap: _pickDate,
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                const Text('Ngày giao dịch:',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                Text(
                  '${_date.day.toString().padLeft(2, '0')}/${_date.month.toString().padLeft(2, '0')}/${_date.year}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PaperCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Ảnh hóa đơn đính kèm',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          _pickReceiptImage(ImageSource.gallery, runOcr: false),
                      icon: const Icon(Icons.attach_file, size: 18),
                      label: Text(_receiptPath == null ? 'Chọn ảnh' : 'Đổi ảnh'),
                    ),
                  ],
                ),
                if (_receiptPath != null && !kIsWeb) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(_receiptPath!),
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 64,
                        alignment: Alignment.center,
                        child: Text(_receiptPath!),
                      ),
                    ),
                  ),
                ],
                if (_ocrLatencyMs != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Đã đính kèm dữ liệu OCR · Độ trễ ${_ocrLatencyMs}ms',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _isSaving ? null : _submit,
            child: Text(
              _isSaving
                  ? 'Đang lưu...'
                  : (_isEditing ? 'Cập nhật giao dịch' : 'Lưu giao dịch'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReviewRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
