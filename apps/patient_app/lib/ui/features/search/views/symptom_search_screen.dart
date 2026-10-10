import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/widgets/medicine_information_section.dart';
import 'package:yakri_patient/ui/core/widgets/mfds_source_mark.dart';
import 'package:yakri_patient/data/repositories/medicine_photo_repository.dart';
import 'package:yakri_patient/domain/models/medicine_photo.dart';
import 'package:yakri_patient/ui/core/widgets/medicine_photo_reference.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/features/search/widgets/symptom_selector.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/data/repositories/symptom_search_repository.dart';
import 'package:yakri_patient/domain/models/symptom_medicine.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';

class SymptomSearchScreen extends StatefulWidget {
  const SymptomSearchScreen({required this.repository, this.initialSymptom, super.key});
  final SymptomSearchRepository repository;
  final SymptomKeyword? initialSymptom;

  @override
  State<SymptomSearchScreen> createState() => _SymptomSearchScreenState();
}

class _SymptomSearchScreenState extends State<SymptomSearchScreen> {
  SymptomKeyword? _selected;
  Future<SymptomSearchResult>? _future;
  int _page = 0;
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _changePage(int page) {
    setState(() => _page = page);
    _scrollController.jumpTo(0);
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialSymptom case final symptom?) {
      _selected = symptom;
      _page = 0;
      _future = widget.repository.search(symptom);
    }
  }

  void _search(SymptomKeyword symptom) {
    setState(() {
      _selected = symptom;
      _page = 0;
      _future = widget.repository.search(symptom);
    });
  }

  Future<void> _openDetails(SymptomMedicine item, DateTime fetchedAt) async {
    final selected = await Navigator.of(context).push<SymptomMedicine>(
      YakriRoute(
        builder: (_) => _MedicineInformationScreen(item: item, fetchedAt: fetchedAt),
      ),
    );
    if (selected != null && mounted) Navigator.of(context).pop(selected);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('현재 증상으로 빠르게 찾기')),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListView(
          controller: _scrollController,
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            Text('어떤 정보를 찾으세요?', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('선택한 단어가 공식 효능에 포함된 일반의약품 정보를 찾아요. 복용 전 약사에게 확인해 주세요.'),
            const SizedBox(height: 16),
            SymptomSelector(
              selected: _selected,
              onSelected: _search,
              onCategoryChanged: () => setState(() {
                _selected = null;
                _future = null;
                _page = 0;
              }),
            ),
            if (_selected != null && _selected!.label != _selected!.searchTerm)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('공식 효능 검색어: ${_selected!.searchTerm}'),
              ),
            const SizedBox(height: 24),
            if (_future == null) const Text('위에서 증상 항목을 선택해 주세요.'),
            if (_future != null)
              FutureBuilder<SymptomSearchResult>(
                key: ObjectKey(_future),
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('공식 효능 정보를 확인하고 있어요'),
                          ],
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(error is SymptomSearchException ? error.message : '정보를 불러오지 못했어요.'),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: YakriButtonHaptics.tap(() => _search(_selected!)),
                          child: const Text('다시 시도'),
                        ),
                      ],
                    );
                  }
                  final result = snapshot.data!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        children: [
                          Text(
                            '${result.items.length}개 · 약품명순',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          _SourceButton(fetchedAt: result.fetchedAt),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (result.items.isEmpty)
                        const Text('공식 효능에서 해당 단어를 찾지 못했어요. 약품명으로 검색하거나 약사에게 문의해 주세요.'),
                      if (result.items.length > 20)
                        Row(
                          children: [
                            TextButton(
                              onPressed: YakriButtonHaptics.tap(
                                _page > 0 ? () => _changePage(_page - 1) : null,
                              ),
                              child: const Text('이전'),
                            ),
                            Expanded(
                              child: Text(
                                '${_page + 1} / ${(result.items.length / 20).ceil()} 페이지',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            TextButton(
                              onPressed: YakriButtonHaptics.tap(
                                (_page + 1) * 20 < result.items.length
                                    ? () => _changePage(_page + 1)
                                    : null,
                              ),
                              child: const Text('다음'),
                            ),
                          ],
                        ),
                      for (final item in result.items.skip(_page * 20).take(20))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _MedicineCard(
                            item: item,
                            onTap: () => _openDetails(item, result.fetchedAt),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    ),
  );
}

String _date(DateTime value) => value.toLocal().toString().split('.').first;

class _MedicineInformationScreen extends StatelessWidget {
  const _MedicineInformationScreen({required this.item, required this.fetchedAt});
  final SymptomMedicine item;
  final DateTime fetchedAt;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('약품 정보 확인')),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            Text(item.name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(item.manufacturer, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            _MedicinePhoto(item: item, height: 180),
            const SizedBox(height: 8),
            const Text('낱알사진은 식별 참고용입니다. 사진만으로 약을 판단하지 마세요.'),
            const SizedBox(height: 16),
            const Text('효능 정보 검색 결과예요. 본인에게 맞는 약인지는 약사에게 확인해 주세요. 현재 허가·판매 상태를 보증하지 않습니다.'),
            for (final section in [
              ('효능', item.efficacy),
              ('주의사항 경고', item.warning),
              ('사용상 주의사항', item.precautions),
              ('상호작용', item.interactions),
              ('부작용', item.sideEffects),
            ]) ...[
              const SizedBox(height: 24),
              MedicineInformationSection(title: section.$1, text: section.$2),
            ],
            const SizedBox(height: 24),
            Text('품목기준코드 ${item.itemSeq}'),
            _SourceButton(fetchedAt: fetchedAt, updatedAt: item.updatedAt),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: YakriButtonHaptics.tap(() => Navigator.of(context).pop(item)),
              child: const Text('이 약품명으로 검색하기'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({required this.item, required this.onTap});
  final SymptomMedicine item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      enableFeedback: false,
      onTap: YakriButtonHaptics.tap(onTap),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(height: 1.35),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.manufacturer,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: context.palette.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.chevron_right),
              ],
            ),
            const SizedBox(height: 16),
            _MedicinePhoto(item: item, height: 100),
            const SizedBox(height: 16),
            Text(
              '공식 효능',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: context.palette.textSecondary),
            ),
            const SizedBox(height: 6),
            Text(
              item.efficacy,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.55),
            ),
            const SizedBox(height: 12),
            Text(
              '효능·주의사항 자세히 보기',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: context.palette.textSecondary),
            ),
          ],
        ),
      ),
    ),
  );
}

class _MedicinePhoto extends StatelessWidget {
  const _MedicinePhoto({required this.item, required this.height});
  final SymptomMedicine item;
  final double height;
  @override
  Widget build(BuildContext context) => FutureBuilder<MedicinePhotoIndex>(
    future: const AssetMedicinePhotoRepository().load(),
    builder: (context, snapshot) {
      final photo = snapshot.data?.byItemSeq(item.itemSeq);
      return Column(
        children: [
          MedicinePhotoImage(
            url: photo?.imageUrl ?? item.imageUrl,
            label: item.name,
            height: height,
          ),
          for (final package in photo?.packagePhotos ?? const <MedicinePackagePhoto>[])
            MedicinePackagePhotoCard(photo: package),
        ],
      );
    },
  );
}

class _SourceButton extends StatelessWidget {
  const _SourceButton({required this.fetchedAt, this.updatedAt});
  final DateTime fetchedAt;
  final String? updatedAt;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.info_outline, size: 16),
    label: const Text('출처 보기'),
    onPressed: YakriButtonHaptics.tap(
      () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MfdsSourceMark(),
                  const SizedBox(height: 20),
                  Text('데이터 출처', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  const SelectableText('효능·주의사항: 식품의약품안전처_의약품개요정보(e약은요)'),
                  const SizedBox(height: 8),
                  const SelectableText('사진: 식품의약품안전처_의약품 낱알식별 정보 및 e약은요'),
                  const SizedBox(height: 12),
                  Text('데이터 조회 ${_date(fetchedAt)}'),
                  if (updatedAt != null) Text('원천 수정일 ${updatedAt!.isEmpty ? '정보 없음' : updatedAt}'),
                  const SizedBox(height: 16),
                  const Text(
                    'YakRi가 공공데이터를 활용해 제공하는 정보입니다. 식품의약품안전처가 YakRi를 운영하거나 특정 약품을 추천한다는 의미는 아닙니다.',
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('공공데이터포털에서 확인'),
                    onPressed: YakriButtonHaptics.tap(() async {
                      final opened = await launchUrl(
                        Uri.parse('https://www.data.go.kr/data/15075057/openapi.do'),
                        mode: LaunchMode.externalApplication,
                      );
                      if (!opened && context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(content: Text('출처 페이지를 열지 못했어요.')));
                      }
                    }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
