import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';

String? _officialCategoryLabel(MedicineCatalogItem item) => switch (item.category) {
  'prescription' => '기준정보상 전문의약품 · 원칙적으로 처방전 조제 대상',
  'non_prescription' => '기준정보상 일반의약품',
  _ => null,
};

String _productDetails(MedicineCatalogItem item) => [
  ?_officialCategoryLabel(item),
  if (item.supportingLabel.isNotEmpty) item.supportingLabel,
].join(' · ');

/// Searches every OCR keyword in one view; each official product still needs
/// an explicit user selection before the multi-item inquiry can continue.
class PrescriptionBatchSearchScreen extends StatefulWidget {
  const PrescriptionBatchSearchScreen({
    required this.medicineNames,
    required this.repository,
    super.key,
    this.source = MedicineScanSource.prescription,
  });

  final List<String> medicineNames;
  final MedicineCatalogRepository repository;
  final MedicineScanSource source;

  @override
  State<PrescriptionBatchSearchScreen> createState() => _PrescriptionBatchSearchScreenState();
}

class _CandidateSearch {
  _CandidateSearch(String name) : controller = TextEditingController(text: name);

  final TextEditingController controller;
  List<MedicineCatalogItem> results = const [];
  MedicineCatalogItem? selected;
  String? error;
  bool loading = false;
  bool searched = false;
  bool expanded = false;
  int requestId = 0;

  void dispose() => controller.dispose();
}

class _PrescriptionBatchSearchScreenState extends State<PrescriptionBatchSearchScreen> {
  late final List<_CandidateSearch> _candidates;

  @override
  void initState() {
    super.initState();
    _candidates = [for (final name in widget.medicineNames) _CandidateSearch(name)];
    WidgetsBinding.instance.addPostFrameCallback((_) => _searchInitial());
  }

  @override
  void dispose() {
    for (final candidate in _candidates) {
      candidate.requestId++;
      candidate.dispose();
    }
    super.dispose();
  }

  Future<void> _searchInitial() async {
    // Search three keywords together so larger OCR lists do not flood the API.
    for (var start = 0; start < _candidates.length; start += 3) {
      if (!mounted) return;
      final end = (start + 3).clamp(0, _candidates.length);
      await Future.wait([
        for (var index = start; index < end; index++) _searchAt(index),
      ]);
    }
  }

  Future<void> _searchAt(int index) async {
    final candidate = _candidates[index];
    final query = candidate.controller.text.trim();
    final requestId = ++candidate.requestId;
    if (query.length < 2) {
      setState(() {
        candidate.loading = false;
        candidate.searched = true;
        candidate.results = const [];
        candidate.selected = null;
        candidate.error = '검색어를 두 글자 이상 입력해 주세요.';
      });
      return;
    }
    setState(() {
      candidate.loading = true;
      candidate.searched = true;
      candidate.results = const [];
      candidate.selected = null;
      candidate.error = null;
      candidate.expanded = false;
    });
    try {
      final results = await widget.repository.search(query, limit: 20);
      if (!mounted || candidate.requestId != requestId) return;
      setState(() {
        candidate.results = results;
        candidate.loading = false;
      });
    } on MedicineCatalogRepositoryException catch (error) {
      if (!mounted || candidate.requestId != requestId) return;
      setState(() {
        candidate.error = error.message;
        candidate.loading = false;
      });
    } catch (_) {
      if (!mounted || candidate.requestId != requestId) return;
      setState(() {
        candidate.error = '기준정보를 불러오지 못했어요. 다시 검색해 주세요.';
        candidate.loading = false;
      });
    }
  }

  void _queryChanged(int index) {
    final candidate = _candidates[index];
    setState(() {
      candidate.requestId++;
      candidate.loading = false;
      candidate.searched = false;
      candidate.results = const [];
      candidate.selected = null;
      candidate.error = null;
    });
  }

  bool get _allSelected =>
      _candidates.isNotEmpty &&
      _candidates.every(
        (candidate) =>
            !candidate.loading && candidate.selected?.productCode.trim().isNotEmpty == true,
      );

  bool get _hasDuplicateProducts {
    final codes = [
      for (final candidate in _candidates)
        if (candidate.selected case final selected?) selected.productCode,
    ];
    return codes.length != codes.toSet().length;
  }

  void _continue() {
    if (!_allSelected || _hasDuplicateProducts) return;
    Navigator.of(context).pop([
      for (final candidate in _candidates) candidate.selected!,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _candidates.where((candidate) => candidate.selected != null).length;
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: Text(widget.source == MedicineScanSource.medicineBag ? '약봉투 약품 찾기' : '처방전 약품 찾기'),
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            key: const Key('prescription-batch-search'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(vertical: 20),
            children: [
              Text(
                '${_candidates.length}개 약품을 한 화면에서 찾아요',
                style: TextStyle(
                  color: context.palette.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.source == MedicineScanSource.medicineBag ? '약봉투' : '처방전'}에서 찾은 검색어마다 공식 제품을 하나씩 선택해 주세요.',
                style: TextStyle(color: context.palette.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 14),
              Text(
                '$selectedCount/${_candidates.length}개 제품 선택',
                style: TextStyle(color: context.palette.accent, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              for (var index = 0; index < _candidates.length; index++) ...[
                _candidateCard(index),
                const SizedBox(height: 14),
              ],
              if (_hasDuplicateProducts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    '같은 공식 제품을 두 번 선택했어요. 각 약품을 다시 확인해 주세요.',
                    style: TextStyle(color: context.palette.warning),
                  ),
                ),
              FilledButton.icon(
                key: const Key('prescription-batch-continue'),
                onPressed: YakriButtonHaptics.tap(
                  _allSelected && !_hasDuplicateProducts ? _continue : null,
                ),
                icon: const Icon(LucideIcons.check),
                label: Text('${_candidates.length}개 약품으로 문의 계속하기'),
              ),
              const SizedBox(height: 12),
              Text(
                '검색 결과는 기준정보이며 재고나 조제 가능 여부를 뜻하지 않아요.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _candidateCard(int index) {
    final candidate = _candidates[index];
    final selected = candidate.selected;
    final shownResults = candidate.expanded
        ? candidate.results
        : candidate.results.take(4).toList();
    return Container(
      key: Key('prescription-batch-candidate-$index'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        border: Border.all(
          color: selected == null ? context.palette.border : context.palette.accent,
        ),
        borderRadius: BorderRadius.circular(YakriRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${widget.source == MedicineScanSource.medicineBag ? '약봉투' : '처방전'} 후보 ${index + 1}',
            style: TextStyle(color: context.palette.accent, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            key: Key('prescription-batch-query-$index'),
            controller: candidate.controller,
            onChanged: (_) => _queryChanged(index),
            onSubmitted: (_) => _searchAt(index),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: '약품 검색어',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: '후보 ${index + 1} 다시 검색',
                onPressed: () => _searchAt(index),
                icon: const Icon(LucideIcons.search),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (candidate.loading)
            const LinearProgressIndicator(minHeight: 3)
          else if (candidate.error case final error?)
            Text(error, style: TextStyle(color: context.palette.warning))
          else if (selected != null) ...[
            Text(
              selected.displayName,
              style: TextStyle(
                color: context.palette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_officialCategoryLabel(selected) case final label?)
              Text(label, style: TextStyle(color: context.palette.accent)),
            if (selected.supportingLabel.isNotEmpty)
              Text(
                selected.supportingLabel,
                style: TextStyle(color: context.palette.textSecondary),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => candidate.selected = null),
                child: const Text('다른 제품 선택'),
              ),
            ),
          ] else if (candidate.searched && candidate.results.isEmpty)
            Text(
              '이 검색어와 일치하는 공식 제품을 확인하지 못했어요. ${widget.source == MedicineScanSource.medicineBag ? '약봉투' : '처방전'}의 제품명·함량을 다시 확인하거나 약사에게 문의해 주세요. 검색 결과만으로 처방전 필요 여부를 판단하지 않아요.',
              style: TextStyle(color: context.palette.textSecondary),
            )
          else if (candidate.results.isNotEmpty) ...[
            Text(
              '공식 제품 ${candidate.results.length}개 표시${candidate.results.length == 20 ? ' · 더 정확한 이름·함량으로 좁혀 검색할 수 있어요' : ''}',
              style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
            ),
            for (final item in shownResults)
              Material(
                type: MaterialType.transparency,
                child: ListTile(
                  key: Key('prescription-batch-result-$index-${item.productCode}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.displayName),
                  subtitle: _productDetails(item).isEmpty ? null : Text(_productDetails(item)),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: item.productCode.trim().isEmpty
                      ? null
                      : () => setState(() => candidate.selected = item),
                ),
              ),
            if (!candidate.expanded && candidate.results.length > 4)
              TextButton(
                onPressed: () => setState(() => candidate.expanded = true),
                child: Text('결과 ${candidate.results.length - 4}개 더 보기'),
              ),
          ],
        ],
      ),
    );
  }
}
