import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/data/repositories/inventory_ocr_repository.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/inventory_ocr_editor.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';
import 'package:intl/intl.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/features/admin/widgets/admin_review_card.dart';
import 'package:yakri_patient/ui/features/pharmacy/view_models/pharmacy_inventory_view_model.dart';

class PharmacyInventoryScreen extends StatefulWidget {
  const PharmacyInventoryScreen({
    super.key,
    required this.repository,
    this.ocr,
    this.enableMysqlDemo = const bool.fromEnvironment('ENABLE_INVENTORY_MYSQL_DEMO'),
  });
  final PharmacyInventoryRepository repository;
  final bool enableMysqlDemo;
  final InventoryOcrRepository? ocr;
  @override
  State<PharmacyInventoryScreen> createState() => _PharmacyInventoryScreenState();
}

class _PharmacyInventoryScreenState extends State<PharmacyInventoryScreen>
    with WidgetsBindingObserver {
  late final PharmacyInventoryViewModel model;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    model = PharmacyInventoryViewModel(widget.repository, ocr: widget.ocr)..loadPharmacies();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    model.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      model.show();
      if (!model.busy) model.loadPharmacies();
    } else if ([
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.detached,
    ].contains(state)) {
      model.hide();
    }
  }

  Future<void> _scanStock({bool camera = false}) async {
    final pharmacyId = model.selected;
    if (pharmacyId == null) return;
    final draft = await model.recognizeStock(camera: camera);
    if (!mounted || draft == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      showDragHandle: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .88,
        child: InventoryOcrEditor(
          initialRows: draft.rows,
          previewBytes: draft.previewBytes,
          onValidate: (rows, asOf) =>
              model.prepareOcrDraft(rows, asOf, expectedPharmacyId: pharmacyId),
          error: () => model.error,
        ),
      ),
    );
  }

  void _template() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('CSV 양식', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            const SelectableText(inventoryCsvHeader),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(const ClipboardData(text: '$inventoryCsvHeader\n'));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('빈 CSV 양식의 열 이름을 복사했어요.')));
              },
              icon: const Icon(Icons.copy),
              label: const Text('양식 열 이름 복사'),
            ),
            const SizedBox(height: 16),
            const Text(
              'UTF-8 CSV ·1MB 이하 ·500품목 이하\n정확한 코드·제품명·함량을 사용하세요. 수량 단위를 보존하고 개인정보·처방·판매금액 열은 제외해 주세요. 시각에는 시간대를 포함해야 합니다.',
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(
      context: context,
      title: const Text('약국 재고 관리'),
      actions: [
        IconButton(
          onPressed: model.loadPharmacies,
          tooltip: '재고 새로고침',
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListenableBuilder(
          listenable: model,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              Text('재고를 한 번에 가져오세요', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              const Text('기준시각의 재고 기록입니다. 실시간 잔량이나 조제 가능을 보증하지 않아요. CSV에 없는 품목은 변경하지 않습니다.'),
              const SizedBox(height: 20),
              if (model.error != null)
                AdminReviewCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(model.error!, key: const Key('inventory-error')),
                      TextButton(onPressed: model.loadPharmacies, child: const Text('다시 확인')),
                    ],
                  ),
                ),
              if (model.notice != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(model.notice!),
                ),
              if (!model.loading && model.pharmacies.isEmpty)
                const AdminReviewCard(
                  child: Text('재고를 관리할 수 있는 승인된 소속 약국이 없어요. 공공 약국 조회 권한만으로 재고를 관리할 수는 없습니다.'),
                ),
              if (model.pharmacies.isNotEmpty) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in model.pharmacies)
                      ChoiceChip(
                        label: Text(p.name),
                        selected: model.selected == p.id,
                        onSelected: model.busy ? null : (_) => model.choose(p.id),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const Key('inventory-csv'),
                  onPressed: model.busy ? null : () => model.prepare(),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('CSV 가져오기'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('inventory-ocr-gallery'),
                      onPressed: model.busy ? null : () => _scanStock(),
                      icon: const Icon(Icons.document_scanner_outlined),
                      label: const Text('재고표 사진 인식'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('inventory-ocr-camera'),
                      onPressed: model.busy ? null : () => _scanStock(camera: true),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('재고표 촬영'),
                    ),
                  ],
                ),
                const Text('인쇄 재고표는 기기에서 인식해요. 약사가 수정·확인한 초안만 서버 검증 후 반영할 수 있어요.'),
                if (widget.enableMysqlDemo)
                  OutlinedButton.icon(
                    key: const Key('inventory-mysql'),
                    onPressed: model.busy ? null : () => model.prepare(mysql: true),
                    icon: const Icon(Icons.storage_outlined),
                    label: const Text('MySQL 모의 DB 가져오기'),
                  ),
                TextButton(onPressed: _template, child: const Text('CSV 양식·주의사항 보기')),
                if (model.busy) const LinearProgressIndicator(),
                if (model.preview case final preview?)
                  AdminReviewCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('반영 전 확인', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(
                          '${preview.rows.length}품목 · ${preview.source == 'mysql_demo' ? 'MySQL 모의 데이터' : 'CSV'}',
                        ),
                        for (final e in preview.errors) Text(e),
                        SizedBox(
                          height: preview.rows.length > 3 ? 260 : 160,
                          child: ListView(
                            children: [
                              for (final r in preview.rows)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(r.name),
                                  subtitle: Text(
                                    '${r.quantity}${r.unit} · ${DateFormat('yyyy-MM-dd HH:mm').format(r.asOf.toLocal())} 기준',
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Text('이 버튼을 누르기 전에는 재고가 바뀌지 않아요. 제품·수량·단위·기준시각을 대조해 주세요.'),
                        const SizedBox(height: 12),
                        FilledButton(
                          key: const Key('inventory-commit'),
                          onPressed: model.busy || !preview.canCommit ? null : model.commit,
                          child: const Text('확인한 재고 반영'),
                        ),
                        TextButton(
                          onPressed: model.busy ? null : model.dismissPreview,
                          child: const Text('미리보기 닫기'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                TextField(
                  key: const Key('inventory-search'),
                  enabled: !model.busy,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: '약품명·코드 검색'),
                  onSubmitted: (v) {
                    if (model.busy) return;
                    model.search = v;
                    model.offset = 0;
                    model.load();
                  },
                ),
                if (model.loading) const Center(child: CircularProgressIndicator()),
                Text('조회 ${model.total}품목'),
                if (!model.loading && model.rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('등록된 재고가 없거나 검색 결과가 없어요. CSV를 가져와 내용을 확인해 주세요.'),
                  ),
                for (final r in model.rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AdminReviewCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.name.replaceFirstMapped(
                              RegExp(r'_\(([^()]*)\)$'),
                              (match) => '\n(${match[1]})',
                            ),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${r.quantity} ${r.unit}',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text('코드 ${r.code}'),
                          Text('${DateFormat('yyyy-MM-dd HH:mm').format(r.asOf.toLocal())} 기준'),
                          Text(
                            r.source == 'mysql_demo'
                                ? 'MySQL 모의 데이터 · 실제 약국 재고 아님'
                                : 'CSV로 확인한 재고 기록',
                          ),
                          if (r.stale) const Text('24시간 이전 자료 · 재확인 필요'),
                        ],
                      ),
                    ),
                  ),
                Wrap(
                  spacing: 12,
                  children: [
                    TextButton(
                      onPressed: model.busy || model.loading || model.offset == 0
                          ? null
                          : () {
                              model.offset -= 50;
                              model.load();
                            },
                      child: const Text('이전50품목'),
                    ),
                    TextButton(
                      onPressed: model.busy || model.loading || model.offset + 50 >= model.total
                          ? null
                          : () {
                              model.offset += 50;
                              model.load();
                            },
                      child: const Text('다음50품목'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
