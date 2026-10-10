import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

class AdminReviewCard extends StatelessWidget {
  const AdminReviewCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.palette.surface,
      borderRadius: YakriRadius.lgAll,
      border: Border.all(color: context.palette.border),
    ),
    child: child,
  );
}
