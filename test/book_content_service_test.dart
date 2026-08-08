import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:elibra_app/data/api/book_content_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

Uint8List _buildSamplePdf({required String text}) {
  final doc = PdfDocument();
  final page = doc.pages.add();
  page.graphics.drawString(
    text,
    PdfStandardFont(PdfFontFamily.helvetica, 12),
    bounds: const Rect.fromLTWH(20, 20, 400, 600),
  );
  final bytes = Uint8List.fromList(doc.saveSync());
  doc.dispose();
  return bytes;
}

void main() {
  group('BookContentService.pagesFromPlainText', () {
    test('paginates long text and prefixes first page', () {
      final pages = BookContentService.pagesFromPlainText(
        'Word ' * 400,
        title: 'Fast Reader',
        author: 'Ada',
        charsPerPage: 200,
        limit: 5,
      );

      expect(pages, isNotEmpty);
      expect(pages.length, lessThanOrEqualTo(5));
      expect(pages.first.content, contains('Fast Reader'));
      expect(pages.first.content, contains('Ada'));
      expect(pages.first.chapter, 'Page 1');
    });

    test('returns empty for blank text', () {
      final pages = BookContentService.pagesFromPlainText(
        '   ',
        title: 'T',
        author: 'A',
      );
      expect(pages, isEmpty);
    });
  });

  group('BookContentService PDF helpers', () {
    test('looksLikePdf detects %PDF header', () {
      expect(
        BookContentService.looksLikePdf(
          Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]),
        ),
        isTrue,
      );
      expect(
        BookContentService.looksLikePdf(Uint8List.fromList([1, 2, 3])),
        isFalse,
      );
    });

    test('pagesFromPdfBytes extracts text into reader pages', () {
      final pdfBytes = _buildSamplePdf(
        text: 'Once upon a time in the digital library of E-Libra.',
      );
      expect(BookContentService.looksLikePdf(pdfBytes), isTrue);

      final pages = BookContentService.pagesFromPdfBytes(
        pdfBytes,
        title: 'Sample PDF',
        author: 'Tester',
        charsPerPage: 80,
      );

      expect(pages, isNotEmpty);
      final joined = pages.map((p) => p.content).join(' ');
      expect(joined.toLowerCase(), contains('digital library'));
      expect(pages.first.content, contains('Sample PDF'));
    });

    test('pagesFromPdfBytes returns empty for invalid bytes', () {
      final pages = BookContentService.pagesFromPdfBytes(
        Uint8List.fromList([0, 1, 2, 3, 4, 5]),
        title: 'Bad',
        author: 'X',
      );
      expect(pages, isEmpty);
    });
  });
}
