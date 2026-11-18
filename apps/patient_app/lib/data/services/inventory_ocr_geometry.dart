import 'dart:math' as math;

class _StockBlock {
  const _StockBlock(this.text, this.left, this.top, this.width, this.height);
  final String text;
  final double left, top, width, height;
  double get center => top + height / 2;
  double get bottom => top + height;
}

class _StockLine {
  _StockLine(_StockBlock block) : anchor = block, cells = [block];
  final _StockBlock anchor;
  final List<_StockBlock> cells;
  bool ambiguous = false;
}

/// Reassembles only unambiguous same-baseline cells. Coordinates are normalized
/// against the oriented image with a top-left origin on both native platforms.
/// No column inference, arithmetic, code repair or cross-row chaining occurs.
List<String> groupInventoryOcrBlocks(List<dynamic> values) {
  if (values.length > 2000) throw const FormatException('Too many OCR blocks');
  var length = 0;
  final blocks = <_StockBlock>[];
  for (final value in values) {
    if (value is! Map || value['text'] is! String) {
      throw const FormatException('Invalid OCR block');
    }
    final rawText = value['text'] as String;
    length += rawText.length;
    final text = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (length > 100000) throw const FormatException('OCR text too large');
    double coordinate(String key) {
      final n = value[key];
      if (n is! num || !n.isFinite) throw const FormatException('Invalid OCR coordinate');
      return n.toDouble();
    }

    final left = coordinate('left'), top = coordinate('top');
    final width = coordinate('width'), height = coordinate('height');
    if (left < 0 ||
        top < 0 ||
        width <= 0 ||
        height <= 0 ||
        left + width > 1.00001 ||
        top + height > 1.00001) {
      throw const FormatException('OCR coordinate out of range');
    }
    if (text.isNotEmpty) blocks.add(_StockBlock(text, left, top, width, height));
  }
  blocks.sort((a, b) {
    final vertical = a.center.compareTo(b.center);
    return vertical == 0 ? a.left.compareTo(b.left) : vertical;
  });
  final lines = <_StockLine>[];
  for (final block in blocks) {
    final matches = lines.where((line) {
      final anchor = line.anchor;
      final smallHeight = math.min(anchor.height, block.height);
      final overlap = math.min(anchor.bottom, block.bottom) - math.max(anchor.top, block.top);
      return (anchor.center - block.center).abs() <= smallHeight * .35 &&
          overlap >= smallHeight * .6;
    }).toList();
    if (matches.isEmpty) {
      lines.add(_StockLine(block));
    } else if (matches.length == 1) {
      matches.single.cells.add(block);
    } else {
      for (final match in matches) {
        match.ambiguous = true;
      }
    }
    // Ambiguous intersecting rows are discarded rather than partially joined.
  }
  final result = <String>[];
  for (final line in lines) {
    if (line.ambiguous) continue;
    line.cells.sort((a, b) => a.left.compareTo(b.left));
    var overlaps = false;
    for (var i = 1; i < line.cells.length; i++) {
      if (line.cells[i - 1].left + line.cells[i - 1].width > line.cells[i].left + .002) {
        overlaps = true;
        break;
      }
    }
    if (!overlaps) result.add(line.cells.map((cell) => cell.text).join('  '));
  }
  return result;
}
