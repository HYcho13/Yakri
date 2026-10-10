import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/widgets/medicine_photo_reference.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/domain/models/saved_medicine.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

class SavedMedicinesScreen extends StatefulWidget {
  const SavedMedicinesScreen({required this.repository, super.key});

  final SavedMedicineRepository repository;

  @override
  State<SavedMedicinesScreen> createState() => _SavedMedicinesScreenState();
}

class _SavedMedicinesScreenState extends State<SavedMedicinesScreen> {
  List<SavedMedicine>? _medicines;
  String? _error;
  bool? _syncEnabled;
  int _legacyCount = 0;
  bool _syncBusy = false;

  Future<void> _resolve() async {
    try {
      final repository = widget.repository;
      final syncEnabled = repository is MedicationSyncRepository
          ? await repository.isSyncEnabled()
          : null;
      final medicines = await repository.fetchAll();
      final legacyCount = repository is MedicationSyncRepository
          ? (await repository.previewLegacyMedicines()).length
          : 0;
      if (mounted) {
        setState(() {
          _medicines = medicines;
          _syncEnabled = syncEnabled;
          _legacyCount = legacyCount;
          _error = null;
        });
      }
    } on Object {
      if (mounted) setState(() => _error = '복용 중인 약을 불러오지 못했어요.');
    }
  }

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _edit({SavedMedicine? medicine}) async {
    final result = await showModalBottomSheet<SavedMedicine>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MedicineEditorSheet(medicine: medicine),
    );
    if (result == null || !mounted) return;
    final current = [...?_medicines];
    final index = current.indexWhere((item) => item.id == result.id);
    if (index < 0) {
      current.add(result);
    } else {
      current[index] = result;
    }
    await _save(current);
  }

  Future<void> _remove(SavedMedicine medicine) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('목록에서 삭제할까요?'),
        content: Text(
          _syncEnabled == true
              ? '${medicine.displayName} 정보가 연결된 기기에서 삭제됩니다.'
              : '${medicine.displayName} 정보가 이 기기에서 삭제됩니다.',
        ),
        actions: [
          TextButton(
            onPressed: YakriButtonHaptics.tap(() => Navigator.of(dialogContext).pop(false)),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: YakriButtonHaptics.tap(() => Navigator.of(dialogContext).pop(true)),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _save([
      for (final item in _medicines ?? const <SavedMedicine>[])
        if (item.id != medicine.id) item,
    ]);
  }

  Future<void> _save(List<SavedMedicine> medicines) async {
    final previous = _medicines;
    setState(() {
      _medicines = medicines;
      _error = null;
    });
    try {
      await widget.repository.saveAll(medicines);
    } on Object {
      if (mounted) {
        setState(() {
          _medicines = previous;
          _error = '변경 내용을 저장하지 못했어요. 다시 시도해 주세요.';
        });
      }
    }
  }

  Future<void> _enableSync(MedicationSyncRepository repository) async {
    List<SavedMedicine> legacy;
    try {
      legacy = await repository.previewLegacyMedicines();
    } on Object {
      legacy = const [];
    }
    if (!mounted) return;
    var accepted = false;
    var importLegacy = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, update) => AlertDialog(
          title: const Text('복용약 목록 동기화'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '저장한 약품명·함량·제형을 내 계정에 저장해 웹과 앱에서 볼 수 있습니다. '
                  '약국에는 공유되지 않으며, 동기화를 끄면 서버 목록을 삭제합니다. '
                  '이 기기에는 목록이 남습니다.',
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: accepted,
                  onChanged: (value) => update(() => accepted = value ?? false),
                  title: const Text('건강정보의 계정 저장·동기화에 동의합니다'),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
                if (legacy.isNotEmpty)
                  CheckboxListTile(
                    value: importLegacy,
                    onChanged: (value) => update(() => importLegacy = value ?? false),
                    title: Text('이 기기의 기존 약 ${legacy.length}개도 계정에 가져오기'),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: YakriButtonHaptics.tap(() => Navigator.pop(dialogContext, false)),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: YakriButtonHaptics.tap(
                accepted ? () => Navigator.pop(dialogContext, true) : null,
              ),
              child: const Text('동기화 켜기'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _syncBusy = true);
    try {
      await repository.enableSync(importLegacy: importLegacy);
      await _resolve();
    } on Object {
      if (mounted) setState(() => _error = '동기화를 켜지 못했어요. 연결을 확인하고 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _syncBusy = false);
    }
  }

  Future<void> _disableSync(MedicationSyncRepository repository) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('동기화를 끌까요?'),
        content: const Text('계정의 복용약 목록이 서버에서 삭제됩니다. 이 기기에 저장된 목록은 남습니다.'),
        actions: [
          TextButton(
            onPressed: YakriButtonHaptics.tap(() => Navigator.pop(dialogContext, false)),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: YakriButtonHaptics.tap(() => Navigator.pop(dialogContext, true)),
            child: const Text('끄고 서버 목록 삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _syncBusy = true);
    try {
      await repository.disableSync();
      await _resolve();
    } on Object {
      if (mounted) setState(() => _error = '서버 목록을 삭제하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _syncBusy = false);
    }
  }

  Future<void> _importLegacy(MedicationSyncRepository repository) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('기존 목록 가져오기'),
        content: Text(
          _syncEnabled == true
              ? '이 기기의 기존 약 $_legacyCount개를 현재 계정에 추가하고 웹·앱에 동기화할까요?'
              : '이 기기의 기존 약 $_legacyCount개를 현재 계정의 보안 저장소로 옮길까요? 서버에는 보내지 않습니다.',
        ),
        actions: [
          TextButton(
            onPressed: YakriButtonHaptics.tap(() => Navigator.pop(dialogContext, false)),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: YakriButtonHaptics.tap(() => Navigator.pop(dialogContext, true)),
            child: const Text('가져오기'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _syncBusy = true);
    try {
      await repository.importLegacyMedicines();
      await _resolve();
    } on Object {
      if (mounted) setState(() => _error = '기존 목록을 가져오지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _syncBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('복용 중인 약')),
    floatingActionButton: FloatingActionButton.extended(
      enableFeedback: false,
      key: const Key('add-saved-medicine-button'),
      onPressed: YakriButtonHaptics.tap(_medicines == null || _syncBusy ? null : _edit),
      icon: const Icon(LucideIcons.plus),
      label: const Text('추가'),
    ),
    body: SafeArea(
      child: AdaptiveBody(
        child: _medicines == null
            ? Center(
                child: _error == null
                    ? const CircularProgressIndicator()
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_error!),
                          TextButton(
                            onPressed: YakriButtonHaptics.tap(_resolve),
                            child: const Text('다시 시도'),
                          ),
                        ],
                      ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(0, 20, 0, 96),
                children: [
                  Text(
                    '지금 복용 중인\n약 ${_medicines!.length}개',
                    style: TextStyle(
                      color: context.palette.textPrimary,
                      fontSize: 30,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    _MessageCard(icon: LucideIcons.circleAlert, text: _error!),
                  ],
                  if (widget.repository case final MedicationSyncRepository syncRepository) ...[
                    const SizedBox(height: 18),
                    _MessageCard(
                      icon: _syncEnabled == true ? LucideIcons.cloud : LucideIcons.smartphone,
                      text: _syncEnabled == true
                          ? '내 계정의 복용약 목록이 웹과 앱에 동기화됩니다.'
                          : '현재 목록은 이 기기에만 저장됩니다.',
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      key: const Key('medication-sync-action'),
                      onPressed: YakriButtonHaptics.tap(
                        _syncBusy || _syncEnabled == null
                            ? null
                            : () => _syncEnabled == true
                                  ? _disableSync(syncRepository)
                                  : _enableSync(syncRepository),
                      ),
                      child: Text(_syncEnabled == true ? '동기화 끄기' : '웹·앱 동기화 켜기'),
                    ),
                    if (_legacyCount > 0)
                      TextButton(
                        onPressed: YakriButtonHaptics.tap(
                          _syncBusy ? null : () => _importLegacy(syncRepository),
                        ),
                        child: Text('이 기기의 기존 약 $_legacyCount개 가져오기'),
                      ),
                  ],
                  const SizedBox(height: 24),
                  if (_medicines!.isEmpty)
                    const _EmptyMedicines()
                  else
                    for (final medicine in _medicines!) ...[
                      Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                          leading: const CircleAvatar(child: Icon(LucideIcons.pill)),
                          title: Text(
                            medicine.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                [
                                  medicine.strength,
                                  medicine.dosageForm,
                                ].whereType<String>().join(' · '),
                              ),
                              MedicinePhotoReference(name: medicine.displayName),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            tooltip: '${medicine.displayName} 관리',
                            onOpened: YakriButtonHaptics.activate,
                            enableFeedback: false,
                            onSelected: YakriButtonHaptics.selection(
                              (value) =>
                                  value == 'edit' ? _edit(medicine: medicine) : _remove(medicine),
                            ),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('수정')),
                              PopupMenuItem(value: 'delete', child: Text('삭제')),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  const SizedBox(height: 18),
                  if (widget.repository is! MedicationSyncRepository)
                    const _MessageCard(
                      icon: LucideIcons.smartphone,
                      text: '복용 중인 약 목록은 이 기기에만 저장되고 서버로 보내지 않습니다.',
                    ),
                ],
              ),
      ),
    ),
  );
}

class _MedicineEditorSheet extends StatefulWidget {
  const _MedicineEditorSheet({this.medicine});

  final SavedMedicine? medicine;

  @override
  State<_MedicineEditorSheet> createState() => _MedicineEditorSheetState();
}

class _MedicineEditorSheetState extends State<_MedicineEditorSheet> {
  late final _nameController = TextEditingController(text: widget.medicine?.displayName);
  late final _strengthController = TextEditingController(text: widget.medicine?.strength);
  late final _dosageFormController = TextEditingController(text: widget.medicine?.dosageForm);

  @override
  void dispose() {
    _nameController.dispose();
    _strengthController.dispose();
    _dosageFormController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(
      SavedMedicine(
        id: widget.medicine?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        displayName: name,
        strength: _optional(_strengthController.text),
        dosageForm: _optional(_dosageFormController.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      24,
      4,
      24,
      MediaQuery.viewInsetsOf(context).bottom + 24,
    ),
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.medicine == null ? '복용 중인 약 추가' : '복용 중인 약 수정',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            key: const Key('saved-medicine-name-field'),
            controller: _nameController,
            autofocus: true,
            maxLength: 120,
            decoration: const InputDecoration(labelText: '약품명'),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _strengthController,
                  maxLength: 40,
                  decoration: const InputDecoration(labelText: '함량 (선택)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _dosageFormController,
                  maxLength: 40,
                  decoration: const InputDecoration(labelText: '제형 (선택)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('save-medicine-button'),
            onPressed: YakriButtonHaptics.tap(_save),
            child: const Text('저장하기'),
          ),
        ],
      ),
    ),
  );
}

class _EmptyMedicines extends StatelessWidget {
  const _EmptyMedicines();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Icon(LucideIcons.flaskConical, size: 48),
          const SizedBox(height: 14),
          Text('아직 등록한 약이 없어요', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            '등록하면 함께 확인이 필요한 약이 있을 때 참고할 수 있어요.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.palette.textSecondary, height: 1.5),
          ),
        ],
      ),
    ),
  );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: context.palette.roadIvory,
      borderRadius: BorderRadius.circular(YakriRadius.md),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(height: 1.45))),
      ],
    ),
  );
}

String? _optional(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
