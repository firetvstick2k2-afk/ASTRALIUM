import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_manipulator/io.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart';

Future<void> _writeOnePagePdf(File file, String text) async {
  final document = pw.Document();
  document.addPage(
    pw.Page(
      build: (_) => pw.Center(child: pw.Text(text)),
    ),
  );
  await file.writeAsBytes(await document.save(), flush: true);
}

void main() {
  test('merges file-backed PDF parts without collecting output in memory', () async {
    final directory = await Directory.systemTemp.createTemp('astralium_pdf_merge_');
    final first = File('${directory.path}/first.pdf');
    final second = File('${directory.path}/second.pdf');
    final merged = File('${directory.path}/merged.pdf');
    final engine = Pdf();

    try {
      await _writeOnePagePdf(first, 'ASTRALIUM Seite eins');
      await _writeOnePagePdf(second, 'ASTRALIUM Seite zwei');

      final output = await FileSink.open(merged);
      try {
        await engine.merge([PdfFile(first), PdfFile(second)], output);
      } finally {
        await output.close();
      }

      expect(await merged.exists(), isTrue);
      expect(await merged.length(), greaterThan(0));

      final info = await engine.info(PdfFile(merged));
      expect(info.pageCount, 2);
    } finally {
      await engine.dispose();
      await directory.delete(recursive: true);
    }
  });
}
