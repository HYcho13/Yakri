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
  late final Future<List<SavedMedicine>> _load = widget.repository.fetchAll();
  List<SavedMedicine>? _medicines;
  String? _error;

  Future<void> _resolve() async {
    try {
      final medicines = await _load;
      if (mounted) setState(() => _medicines = medicines);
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
        content: Text('${medicine.displayName} 정보가 이 기기에서 삭제됩니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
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
    setState(() {
      _medicines = medicines;
      _error = null;
    });
    try {
      await widget.repository.saveAll(medicines);
    } on Object {
      if (mounted) setState(() => _error = '변경 내용을 저장하지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('복용 중인 약')),
    floatingActionButton: FloatingActionButton.extended(
      key: const Key('add-saved-medicine-button'),
      onPressed: _medicines == null ? null : _edit,
      icon: const Icon(LucideIcons.plus),
      label: const Text('추가'),
    ),
    body: SafeArea(
      child: AdaptiveBody(
        child: _medicines == null
            ? const Center(child: CircularProgressIndicator())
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
                          subtitle: Text(
                            [
                              medicine.strength,
                              medicine.dosageForm,
                            ].whereType<String>().join(' · '),
                          ),
                          trailing: PopupMenuButton<String>(
                            tooltip: '${medicine.displayName} 관리',
                            onSelected: (value) =>
                                value == 'edit' ? _edit(medicine: medicine) : _remove(medicine),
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
            onPressed: _save,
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
