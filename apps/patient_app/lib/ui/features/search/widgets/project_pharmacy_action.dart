import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/project_pharmacy_repository.dart';

class ProjectPharmacyAction extends StatefulWidget {
  const ProjectPharmacyAction({super.key, required this.repository, required this.onChoose});
  final ProjectPharmacyRepository repository;
  final ValueChanged<ProjectPharmacy> onChoose;
  @override
  State<ProjectPharmacyAction> createState() => _ProjectPharmacyActionState();
}

class _ProjectPharmacyActionState extends State<ProjectPharmacyAction> {
  List<ProjectPharmacy>? _rows;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final rows = await widget.repository.listProjectPharmacies();
      if (mounted) setState(() => _rows = rows);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return TextButton(onPressed: _load, child: const Text('연결된 약국 다시 확인'));
    if (_rows == null || _rows!.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text('연결된 약국', style: Theme.of(context).textTheme.titleMedium),
        for (final pharmacy in _rows!)
          ListTile(
            title: Text(pharmacy.name),
            trailing: const Icon(Icons.arrow_forward),
            subtitle: const Text('선택한 약품으로 문의하기'),
            onTap: () => widget.onChoose(pharmacy),
          ),
      ],
    );
  }
}
