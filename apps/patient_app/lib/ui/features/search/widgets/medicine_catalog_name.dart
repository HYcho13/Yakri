import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// Display grouping only. Never changes the catalog identity sent to the server.
class MedicineNameParts {
  const MedicineNameParts(this.primary, this.details);
  factory MedicineNameParts.from(String registeredName) {
    final start = registeredName.indexOf('(');
    if (start <= 0) return MedicineNameParts(registeredName, '');
    return MedicineNameParts(
      registeredName.substring(0, start).trimRight(),
      registeredName.substring(start),
    );
  }
  final String primary;
  final String details;
}

class MedicineCatalogName extends StatelessWidget {
  const MedicineCatalogName({required this.registeredName, super.key});
  final String registeredName;
  @override
  Widget build(BuildContext context) {
    final parts = MedicineNameParts.from(registeredName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          parts.primary,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (parts.details.isNotEmpty) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              parts.details.replaceAll('_(', '\n('),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.palette.textSecondary, height: 1.5),
            ),
          ),
        ],
      ],
    );
  }
}
