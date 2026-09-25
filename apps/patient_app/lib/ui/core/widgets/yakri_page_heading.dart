import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// Mobile-first page heading shared by the app's task screens.
class YakriPageHeading extends StatelessWidget {
  const YakriPageHeading({
    required this.title,
    this.description,
    super.key,
  });

  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.headlineLarge),
        if (description != null) ...[
          const SizedBox(height: 10),
          Text(
            description!,
            style: theme.textTheme.bodyLarge?.copyWith(color: context.palette.textSecondary),
          ),
        ],
      ],
    );
  }
}
