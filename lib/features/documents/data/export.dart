import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

String cleanText(String text) =>
    text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();

Future<Uint8List> exportText(String title, String input) async {
  final text = cleanText(input);
  if (text.isEmpty) throw const FormatException('Chưa có văn bản để xuất.');
  final font = pw.Font.ttf(
    await rootBundle.load('assets/documents/roboto-regular.ttf'),
  );
  final doc = pw.Document();
  // Bound individual text blocks so a long unbroken OCR line can flow across pages.
  final lines = <String>[];
  for (final paragraph in text.split('\n')) {
    final buffer = StringBuffer();
    for (final rune in paragraph.runes) {
      buffer.writeCharCode(rune);
      if (buffer.length >= 220 || (buffer.length >= 150 && rune == 32)) {
        lines.add(buffer.toString());
        buffer.clear();
      }
    }
    if (buffer.isNotEmpty || paragraph.isEmpty) lines.add(buffer.toString());
  }
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      maxPages: lines.length + 5,
      theme: pw.ThemeData.withFont(base: font),
      build: (_) => [
        pw.Text(title, style: pw.TextStyle(font: font, fontSize: 18)),
        pw.SizedBox(height: 16),
        for (final line in lines)
          pw.Text(
            line.isEmpty ? ' ' : line,
            style: pw.TextStyle(font: font, fontSize: 12, lineSpacing: 3),
          ),
      ],
    ),
  );
  return doc.save();
}
