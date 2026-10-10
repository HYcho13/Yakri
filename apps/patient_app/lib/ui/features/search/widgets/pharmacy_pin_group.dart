import 'dart:ui';

import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_map_style.dart';

typedef ProjectedPharmacy = ({InquiryPharmacy pharmacy, Offset position});

class PharmacyPinGroup {
  PharmacyPinGroup(List<ProjectedPharmacy> entries) : entries = List.unmodifiable(entries);
  final List<ProjectedPharmacy> entries;
  Offset get center =>
      entries.map((entry) => entry.position).reduce((a, b) => a + b) / entries.length.toDouble();
}

/// Pixel proximity changes with map zoom; never changes pharmacy eligibility.
List<PharmacyPinGroup> groupPharmacyPins(List<ProjectedPharmacy> points) {
  final sorted = [...points]..sort((a, b) => a.pharmacy.id.compareTo(b.pharmacy.id));
  final groups = <List<ProjectedPharmacy>>[];
  for (final point in sorted) {
    final group = groups
        .where(
          (group) => group.every(
            (other) => (other.position - point.position).distance < YakriMapStyle.clusterDistance,
          ),
        )
        .firstOrNull;
    if (group == null) {
      groups.add([point]);
    } else {
      group.add(point);
    }
  }
  return [for (final entries in groups) PharmacyPinGroup(entries)];
}
