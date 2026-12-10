import 'package:equatable/equatable.dart';

class ParsedReceipt extends Equatable {
  final int amountVnd;
  final DateTime? transactionDate;
  final String merchantName;
  final String rawText;

  const ParsedReceipt({
    required this.amountVnd,
    required this.transactionDate,
    required this.merchantName,
    required this.rawText,
  });

  @override
  List<Object?> get props => [amountVnd, transactionDate, merchantName, rawText];
}

/// Heuristic Regex Parser cho hóa đơn tiếng Việt (theo Case Study Tuần 11).
abstract final class ReceiptParser {
  static final RegExp _vndRegex = RegExp(
    r'(\d{1,3}(?:[.,]\d{3})+|\d{4,9})\s*(?:đ|d|vnd|vnđ)?',
    caseSensitive: false,
  );

  static final RegExp _dateSlashRegex = RegExp(
    r'\b(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})\b',
  );

  static final RegExp _dateIsoRegex = RegExp(
    r'\b(\d{4})[/-](\d{1,2})[/-](\d{1,2})\b',
  );

  static ParsedReceipt parse(String rawText) {
    final lines = rawText
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final merchantName = lines.isNotEmpty ? lines.first : 'Hóa đơn bán lẻ';

    int totalFromKeyword = 0;
    int maxAmountFound = 0;

    for (final line in lines) {
      final lower = line.toLowerCase();
      final isTotalLine = lower.contains('tổng') ||
          lower.contains('tong') ||
          lower.contains('total') ||
          lower.contains('thanh toán') ||
          lower.contains('thành tiền');

      for (final match in _vndRegex.allMatches(line)) {
        final digits = match.group(1)?.replaceAll(RegExp(r'[.,]'), '') ?? '';
        final value = int.tryParse(digits) ?? 0;
        if (value <= 0 || value > 500000000) continue;

        if (value > maxAmountFound) maxAmountFound = value;
        if (isTotalLine && value > totalFromKeyword) {
          totalFromKeyword = value;
        }
      }
    }

    DateTime? parsedDate;
    final isoMatch = _dateIsoRegex.firstMatch(rawText);
    if (isoMatch != null) {
      final y = int.tryParse(isoMatch.group(1)!) ?? 2026;
      final m = int.tryParse(isoMatch.group(2)!) ?? 1;
      final d = int.tryParse(isoMatch.group(3)!) ?? 1;
      parsedDate = _safeDate(y, m, d);
    } else {
      final dmyMatch = _dateSlashRegex.firstMatch(rawText);
      if (dmyMatch != null) {
        final d = int.tryParse(dmyMatch.group(1)!) ?? 1;
        final m = int.tryParse(dmyMatch.group(2)!) ?? 1;
        var y = int.tryParse(dmyMatch.group(3)!) ?? 2026;
        if (y < 100) y += 2000;
        parsedDate = _safeDate(y, m, d);
      }
    }

    return ParsedReceipt(
      amountVnd: totalFromKeyword > 0 ? totalFromKeyword : maxAmountFound,
      transactionDate: parsedDate,
      merchantName: merchantName,
      rawText: rawText,
    );
  }

  static DateTime? _safeDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime(year, month, day);
  }
}
