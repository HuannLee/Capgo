import 'package:capgo/core/ai/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReceiptParser', () {
    test('trích xuất đúng tổng tiền VND và ngày dạng DD/MM/YYYY', () {
      const sample = '''
BẾP NHỎ SINH VIÊN
Ngày: 13/10/2026
Cơm gà xé: 35.000 đ
Trà đá: 5.000 đ
Tổng thanh toán: 50.000 đ
Cảm ơn quý khách!
''';
      final result = ReceiptParser.parse(sample);

      expect(result.merchantName, 'BẾP NHỎ SINH VIÊN');
      expect(result.amountVnd, 50000);
      expect(result.transactionDate, DateTime(2026, 10, 13));
    });

    test('xử lý hóa đơn định dạng phẩy và ngày ISO YYYY-MM-DD', () {
      const sample = '''
HIGHLANDS COFFEE VKU
2026-12-10
Total: 155,000 VND
''';
      final result = ReceiptParser.parse(sample);

      expect(result.merchantName, 'HIGHLANDS COFFEE VKU');
      expect(result.amountVnd, 155000);
      expect(result.transactionDate, DateTime(2026, 12, 10));
    });

    test('trả về amountVnd = 0 khi ảnh không có số tiền hợp lệ', () {
      final result = ReceiptParser.parse('Ghi chú học tập môn UI/UX');
      expect(result.amountVnd, 0);
      expect(result.transactionDate, isNull);
    });
  });
}
