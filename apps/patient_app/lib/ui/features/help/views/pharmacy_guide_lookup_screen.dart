import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_guide_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/features/help/models/service_help.dart';

class PharmacyGuideLookupScreen extends StatefulWidget {
  const PharmacyGuideLookupScreen({required this.repository, required this.catalog, super.key});

  final PharmacyGuideRepository repository;
  final MedicineCatalogRepository catalog;

  @override
  State<PharmacyGuideLookupScreen> createState() => _PharmacyGuideLookupScreenState();
}

class _PharmacyGuideLookupScreenState extends State<PharmacyGuideLookupScreen> {
  final _pharmacy = TextEditingController();
  final _medicine = TextEditingController();
  List<MedicineCatalogItem>? _candidates;
  MedicineCatalogItem? _selection;
  List<PharmacyGuideRecord>? _records;
  bool _busy = false;
  bool _error = false;

  @override
  void dispose() {
    _pharmacy.dispose();
    _medicine.dispose();
    super.dispose();
  }

  Future<void> _searchMedicine() => _load(() async {
    final matches = await widget.catalog
        .search(_medicine.text.trim(), limit: 8)
        .timeout(const Duration(seconds: 12));
    if (mounted) _candidates = matches;
  });

  Future<void> _lookup() => _load(() async {
    final records = await widget.repository
        .lookupPharmacyGuide(
          _pharmacy.text.trim(),
          productCode: _selection?.productCode,
        )
        .timeout(const Duration(seconds: 12));
    if (mounted) _records = records;
  });

  Future<void> _load(Future<void> Function() load) async {
    setState(() {
      _busy = true;
      _error = false;
      _records = null;
    });
    try {
      await load();
    } catch (_) {
      if (mounted) _error = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _usable(String value) =>
      value.trim().length >= 2 && classifyServiceHelp(value) != ServiceHelpIntent.private;

  String _time(DateTime date) =>
      '${DateFormat('yyyy-MM-dd HH:mm').format(date.toUtc().add(const Duration(hours: 9)))} KST';

  @override
  Widget build(BuildContext context) {
    final en = context.l10n.localeName.startsWith('en');
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: Text(en ? 'Pharmacy stock and hours' : '약국 재고·영업시간'),
      ),
      body: AdaptiveBody(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            Text(en ? 'Enter the pharmacy’s exact name.' : '약국 이름을 정확히 입력해 주세요.'),
            const SizedBox(height: 12),
            TextField(
              controller: _pharmacy,
              enabled: !_busy,
              maxLength: 100,
              decoration: InputDecoration(labelText: en ? 'Pharmacy name' : '약국 이름'),
              onChanged: (_) => setState(() => _records = null),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _medicine,
              enabled: !_busy,
              maxLength: 100,
              decoration: InputDecoration(labelText: en ? 'Medicine name (optional)' : '약품명 (선택)'),
              onChanged: (_) => setState(() {
                _selection = null;
                _candidates = null;
                _records = null;
              }),
            ),
            if (_selection == null && _medicine.text.trim().isNotEmpty)
              OutlinedButton(
                onPressed: !_busy && _usable(_medicine.text) ? _searchMedicine : null,
                child: Text(en ? 'Search the medicine catalog' : '공식 약품 검색'),
              ),
            if (_selection == null)
              for (final item in _candidates ?? const <MedicineCatalogItem>[])
                ListTile(
                  title: Text(item.displayName),
                  subtitle: Text('${item.supportingLabel} · ${item.productCode}'),
                  onTap: _busy ? null : () => setState(() => _selection = item),
                ),
            if (_selection != null)
              Text(
                en ? 'Selected: ${_selection!.displayName}' : '선택한 약품 · ${_selection!.displayName}',
              ),
            FilledButton(
              onPressed:
                  !_busy &&
                      _usable(_pharmacy.text) &&
                      (_medicine.text.trim().isEmpty || _selection != null)
                  ? _lookup
                  : null,
              child: Text(en ? 'Check published records' : '공개 정보 확인'),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_error) Text(en ? 'Could not load data. Try again.' : '정보를 불러오지 못했어요. 다시 시도해 주세요.'),
            if (_candidates?.isEmpty == true)
              Text(en ? 'No matching medicine. Check the name.' : '검색 결과가 없어요. 약품명을 확인해 주세요.'),
            if (_records?.isEmpty == true)
              Text(
                en
                    ? 'No matching pharmacy with published information.'
                    : '공개 정보를 찾지 못했어요. 약국명을 확인하거나 약국에 직접 문의해 주세요.',
              ),
            if (_records case final records?)
              for (final record in records) _recordCard(context, record, en),
          ],
        ),
      ),
    );
  }

  Widget _recordCard(BuildContext context, PharmacyGuideRecord record, bool en) {
    final stockLabel = switch (record.stock) {
      RecordedStock.available => en ? 'Stock was recorded' : 'CSV 기록상 보유',
      RecordedStock.zero => en ? 'Recorded stock was zero' : 'CSV 기록상 재고 0',
      RecordedStock.unknown => en ? 'Stock needs confirmation' : '재고 확인 필요',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(record.name, style: Theme.of(context).textTheme.titleMedium),
            Text(record.address),
            const SizedBox(height: 8),
            Text(record.hours ?? (en ? 'Hours need confirmation' : '영업시간 확인 필요')),
            if (record.hoursConfirmedAt case final date?)
              Text(en ? 'Hours confirmed: ${_time(date)}' : '약국 영업시간 확인 · ${_time(date)}'),
            if (_selection != null) ...[
              const SizedBox(height: 8),
              Text(stockLabel),
              if (record.stockAsOf case final date?)
                Text(en ? 'Stock recorded: ${_time(date)}' : '재고 기록 기준 · ${_time(date)}'),
            ],
            const SizedBox(height: 8),
            Text(
              en
                  ? 'Contact the pharmacy to confirm current stock and temporary closures before visiting.'
                  : '방문 전 현재 재고와 임시 휴무는 약국에 확인해 주세요.',
            ),
          ],
        ),
      ),
    );
  }
}
