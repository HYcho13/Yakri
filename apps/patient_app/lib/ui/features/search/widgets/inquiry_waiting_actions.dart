import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';

class InquiryWaitingActions extends StatelessWidget {
  const InquiryWaitingActions({
    super.key,
    required this.phase,
    required this.pharmacyName,
    this.phoneNumber,
    this.waitedMinutes,
    this.onCall,
    this.onChooseAnother,
  });

  final DemoInquiryPhase phase;
  final String pharmacyName;
  final String? phoneNumber;
  final int? waitedMinutes;
  final VoidCallback? onCall;
  final VoidCallback? onChooseAnother;

  @override
  Widget build(BuildContext context) {
    final waiting =
        phase == DemoInquiryPhase.waitingReceipt || phase == DemoInquiryPhase.waitingResponse;
    final description = switch (phase) {
      DemoInquiryPhase.waitingReceipt => context.l10n.inqWaitReceipt,
      DemoInquiryPhase.waitingResponse => context.l10n.inqWaitResponse,
      DemoInquiryPhase.responseReady => context.l10n.inqReadyHint,
      DemoInquiryPhase.responseStale => context.l10n.inqStaleHint,
      DemoInquiryPhase.responseUnverified => context.l10n.inqUnverifiedHint,
      DemoInquiryPhase.expired => context.l10n.inqExpiredHint,
      DemoInquiryPhase.cancelled => context.l10n.inqCancelledHint,
      DemoInquiryPhase.unavailable => context.l10n.inqUnavailableHint,
    };
    return Card(
      key: const Key('inquiry-next-actions'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.l10n.inqNextActions, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(description),
            if (waiting && waitedMinutes != null) ...[
              const SizedBox(height: 8),
              Text(
                waitedMinutes == 0
                    ? context.l10n.inqJustReceived
                    : context.l10n.inqElapsedMinutes(waitedMinutes!),
              ),
            ],
            const SizedBox(height: 12),
            if (onCall != null) ...[
              Text('$pharmacyName · $phoneNumber'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('call-inquiry-pharmacy-button'),
                onPressed: onCall,
                icon: const Icon(Icons.phone_outlined),
                label: Text(context.l10n.inqCall),
              ),
            ] else
              Text(context.l10n.inqNoPhone),
            if (onChooseAnother != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('choose-another-inquiry-pharmacy-button'),
                onPressed: onChooseAnother,
                icon: const Icon(Icons.location_on_outlined),
                label: Text(context.l10n.inqChooseAnother),
              ),
              Text(context.l10n.inqChooseAnotherHint),
            ],
          ],
        ),
      ),
    );
  }
}
