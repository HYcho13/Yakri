import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';

class OfficialMedicineInformationLink extends StatelessWidget {
  const OfficialMedicineInformationLink({super.key});

  static final _destination = Uri.https('nedrug.mfds.go.kr', '/searchDrug');

  Future<void> _open(BuildContext context) async {
    final failure = context.l10n.officialMedicineInformationLinkFailure;
    try {
      if (await launchUrl(_destination, mode: LaunchMode.externalApplication)) return;
    } on Exception {
      // Some devices have no browser available to the app.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure)));
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.open_in_new, size: 18),
    label: Text(context.l10n.officialMedicineInformationLink),
    onPressed: YakriButtonHaptics.tap(() => _open(context)),
  );
}
