import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:yakri_patient/domain/models/inventory_ocr_draft.dart';

class InventoryOcrEditor extends StatefulWidget {
  const InventoryOcrEditor({
    super.key,
    required this.initialRows,
    this.previewBytes,
    required this.onValidate,
    required this.error,
  });
  final List<InventoryOcrDraftRow> initialRows;
  final Uint8List? previewBytes;
  final Future<bool> Function(List<InventoryOcrDraftRow>, String) onValidate;
  final String? Function() error;
  @override
  State<InventoryOcrEditor> createState() => _InventoryOcrEditorState();
}

class _RowFields {
  _RowFields(InventoryOcrDraftRow row)
    : code = TextEditingController(text: row.code),
      name = TextEditingController(text: row.name),
      quantity = TextEditingController(text: row.quantity),
      unit = TextEditingController(text: row.unit);
  final TextEditingController code, name, quantity, unit;
  InventoryOcrDraftRow get draft => InventoryOcrDraftRow(
    code: code.text,
    name: name.text,
    quantity: quantity.text,
    unit: unit.text,
  );
  void dispose() {
    code.dispose();
    name.dispose();
    quantity.dispose();
    unit.dispose();
  }
}

class _InventoryOcrEditorState extends State<InventoryOcrEditor> {
  late final List<_RowFields> rows = [
    for (final row in widget.initialRows) _RowFields(row),
    if (widget.initialRows.isEmpty) _RowFields(const InventoryOcrDraftRow()),
  ];
  late final MemoryImage? preview = widget.previewBytes == null
      ? null
      : MemoryImage(widget.previewBytes!);
  final asOf = TextEditingController();
  bool verified = false, submitting = false;
  String? error;
  @override
  void dispose() {
    for (final row in rows) {
      row.dispose();
    }
    asOf.dispose();
    if (preview != null) unawaited(preview!.evict());
    super.dispose();
  }

  void changed(String _) => setState(() {
    verified = false;
    error = null;
  });
  Future<void> validate() async {
    if (submitting || !verified) return;
    setState(() {
      submitting = true;
      error = null;
    });
    final success = await widget.onValidate([for (final row in rows) row.draft], asOf.text);
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      setState(() {
        submitting = false;
        error = widget.error() ?? '재고를 검증하지 못했어요. 다시 확인해 주세요.';
      });
    }
  }

  Widget field(
    String label,
    TextEditingController controller, {
    TextInputType? keyboard,
    Key? key,
  }) => TextField(
    key: key,
    controller: controller,
    enabled: !submitting,
    maxLength: label == '제품명·함량·제형' ? 160 : 100,
    keyboardType: keyboard,
    onChanged: changed,
    decoration: InputDecoration(labelText: label, counterText: ''),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !submitting,
    child: SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ListView(
          children: [
            Text('인식한 재고표 확인·수정', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text('자동 분리한 품목 ${widget.initialRows.length}개 · 아직 검증되지 않은 초안이에요.'),
            const Text(
              '줄이나 열이 어긋날 수 있어요. 원본과 대조해 누락된 품목은 직접 추가하고 잘못된 값은 수정해 주세요. 코드·수량·단위를 자동 추정하지 않습니다.',
            ),
            if (preview != null) ...[
              const SizedBox(height: 16),
              Text('원본 재고표 · 이 기기에서만 표시', style: Theme.of(context).textTheme.titleMedium),
              SizedBox(
                height: 240,
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Image(
                    key: const Key('inventory-ocr-local-preview'),
                    image: preview!,
                    fit: BoxFit.contain,
                    semanticLabel: '확인 중인 재고표 원본',
                    errorBuilder: (_, _, _) =>
                        const Text('원본 미리보기를 읽지 못했어요. 값을 대조할 수 없다면 취소 후 다시 선택해 주세요.'),
                  ),
                ),
              ),
              const Text('두 손가락으로 확대해 원본과 대조하세요. 초안을 닫으면 앱의 미리보기 메모리를 해제합니다.'),
            ],
            const SizedBox(height: 16),
            field('인쇄물의 재고 기준시각', asOf, key: const Key('inventory-ocr-asof')),
            const Text(
              '시간대를 포함해 입력해 주세요. 예: 2026-11-17T09:00:00+09:00\n현재 시각이 아니라 원자료의 재고 기준시각을 입력해 주세요.',
            ),
            for (var i = 0; i < rows.length; i++)
              Padding(
                key: ObjectKey(rows[i]),
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '품목 ${i + 1}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: '품목 ${i + 1} 삭제',
                          onPressed: submitting
                              ? null
                              : () {
                                  final removed = rows[i];
                                  setState(() {
                                    rows.removeAt(i);
                                    verified = false;
                                  });
                                  // Dispose after the current TextFields have been removed.
                                  WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => removed.dispose(),
                                  );
                                },
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    field('정확한 약품코드', rows[i].code, key: Key('inventory-ocr-code-$i')),
                    const SizedBox(height: 8),
                    field('제품명·함량·제형', rows[i].name, key: Key('inventory-ocr-name-$i')),
                    const SizedBox(height: 8),
                    field(
                      '재고수량',
                      rows[i].quantity,
                      keyboard: TextInputType.number,
                      key: Key('inventory-ocr-quantity-$i'),
                    ),
                    const SizedBox(height: 8),
                    field('원자료 단위', rows[i].unit, key: Key('inventory-ocr-unit-$i')),
                    const Divider(height: 24),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed: submitting || rows.length >= 500
                  ? null
                  : () => setState(() {
                      rows.add(_RowFields(const InventoryOcrDraftRow()));
                      verified = false;
                    }),
              icon: const Icon(Icons.add),
              label: const Text('누락 품목 추가'),
            ),
            CheckboxListTile(
              key: const Key('inventory-ocr-verified'),
              contentPadding: EdgeInsets.zero,
              value: verified,
              onChanged: submitting || rows.isEmpty
                  ? null
                  : (v) => setState(() => verified = v == true),
              title: const Text('모든 품목과 수량·단위·기준시각을 원본과 대조했어요'),
            ),
            if (error != null)
              Text(
                error!,
                key: const Key('inventory-ocr-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            if (submitting) const LinearProgressIndicator(),
            FilledButton(
              key: const Key('inventory-ocr-validate'),
              onPressed: !verified || submitting ? null : validate,
              child: const Text('확인한 초안을 서버에서 검증'),
            ),
            const Text('확인한5개 재고 필드만 전송합니다. 이미지·OCR 원문은 전송하지 않아요. 다음 미리보기에서 최종 반영해야 저장됩니다.'),
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(context),
              child: const Text('초안 취소'),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    ),
  );
}
