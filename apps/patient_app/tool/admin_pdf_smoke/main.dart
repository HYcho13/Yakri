import 'dart:io';
import 'dart:convert';

import 'package:pdfrx_engine/pdfrx_engine.dart';

Future<void> main() async {
  final contents = '0 0 0 rg 10 10 60 60 re f';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 80 80] /Resources << >> /Contents 4 0 R >>',
    '<< /Length ${contents.length} >>\nstream\n$contents\nendstream',
  ];
  final buffer = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[0];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(utf8.encode(buffer.toString()).length);
    buffer.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = utf8.encode(buffer.toString()).length;
  buffer.write('xref\n0 5\n0000000000 65535 f \n');
  for (final offset in offsets.skip(1)) {
    buffer.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  buffer.write('trailer\n<< /Size 5 /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
  final document = await PdfDocument.openData(
    base64Decode(base64Encode(utf8.encode(buffer.toString()))),
    sourceName: 'synthetic-test-pdf',
  );
  if (document.pages.length != 1) throw StateError('PDF page count mismatch');
  final image = await document.pages.first.render(width: 100, height: 100);
  if (image == null || image.width != 100 || image.height != 100) {
    throw StateError('PDF rendering failed');
  }
  image.dispose();
  await document.dispose();

  stdout.writeln(
    'Synthetic PDF opened and rendered from memory: 1 page, 100x100 pixels',
  );
}
