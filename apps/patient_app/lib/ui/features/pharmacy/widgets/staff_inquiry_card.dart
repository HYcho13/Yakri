import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_response_choices.dart';

class StaffInquiryCard extends StatelessWidget {
  const StaffInquiryCard({
    super.key,
    required this.inquiry,
    required this.drafts,
    required this.busy,
    required this.onSelect,
    required this.onReceive,
    required this.onSend,
  });
  final StaffInquiry inquiry;
  final Map<int, String> drafts;
  final bool busy;
  final void Function(int, String) onSelect;
  final VoidCallback onReceive, onSend;
  @override
  Widget build(BuildContext context) {
    final record = inquiry.record, now = DateTime.now();
    final inactive =
        record.status == 'responded' ||
        record.status == 'cancelled' ||
        !record.expiresAt.isAfter(now);
    final label = switch (record.phaseAt(now)) {
      DemoInquiryPhase.waitingReceipt => context.l10n.staffPhaseNew,
      DemoInquiryPhase.waitingResponse => context.l10n.staffPhaseWaiting,
      DemoInquiryPhase.responseReady => context.l10n.staffCompleted,
      DemoInquiryPhase.responseStale => context.l10n.staffPhaseRecheck,
      DemoInquiryPhase.responseUnverified => context.l10n.staffPhaseUnverified,
      DemoInquiryPhase.expired => context.l10n.staffPhaseExpired,
      DemoInquiryPhase.cancelled => context.l10n.staffCancelled,
      DemoInquiryPhase.unavailable => context.l10n.staffStatusUnknown,
    };
    final selectedCount = List.generate(
      inquiry.medicineNames.length,
      (i) => i,
    ).where((i) => StaffResponseChoices.supports(drafts[i])).length;
    final complete =
        inquiry.medicineNames.isNotEmpty && selectedCount == inquiry.medicineNames.length;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: YakriRadius.lgAll,
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: context.palette.mintSoft,
                  borderRadius: YakriRadius.pillAll,
                ),
                child: Text(
                  label,
                  style: TextStyle(color: context.palette.accent, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${context.l10n.staffInquiryLabel} ${record.id.length > 8 ? record.id.substring(0, 8) : record.id}',
                style: TextStyle(color: context.palette.textSecondary),
              ),
            ],
          ),
          if (record.status == 'responded') ...[
            const SizedBox(height: 12),
            Text(
              switch (inquiry.responseOrigin) {
                'demo_auto' => context.l10n.staffOriginDemo,
                'staff_manual' => context.l10n.staffOriginManual,
                _ => context.l10n.staffOriginUnknown,
              },
              key: const Key('staff-response-origin'),
              style: TextStyle(color: context.palette.textSecondary),
            ),
          ],
          const SizedBox(height: 16),
          Text(record.pharmacyName, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            '${context.l10n.staffMedicineCount(inquiry.medicineNames.length)} · ${context.l10n.staffDueLabel} ${DateFormat('MM.dd HH:mm').format(record.expiresAt.toLocal())}',
            style: TextStyle(color: context.palette.textSecondary),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < inquiry.medicineNames.length; i++) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.palette.surfaceMuted,
                borderRadius: YakriRadius.mdAll,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}. ${inquiry.medicineNames[i]}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  StaffResponseChoices(
                    inquiryId: record.id,
                    index: i,
                    selected: record.status == 'responded' && i < record.responses.length
                        ? record.responses[i].status
                        : drafts[i],
                    disabled: busy || inactive,
                    onSelect: (status) => onSelect(i, status),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            record.status == 'responded'
                ? context.l10n.staffResponseReadOnly
                : context.l10n.staffSelectedProgress(selectedCount, inquiry.medicineNames.length),
            style: TextStyle(
              color: complete && !inactive ? context.palette.accent : context.palette.textSecondary,
              fontWeight: complete && !inactive ? FontWeight.w700 : FontWeight.w400,
              height: 1.5,
            ),
          ),
          if (complete && !inactive) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.staffReviewBeforeSend,
              style: TextStyle(color: context.palette.textSecondary),
            ),
          ],
          const SizedBox(height: 16),
          if (!inactive) ...[
            if (record.status == 'queued')
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(textStyle: Theme.of(context).textTheme.labelLarge),
                onPressed: busy ? null : onReceive,
                icon: const Icon(Icons.mark_email_read_outlined),
                label: Text(context.l10n.staffReceive),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: ValueKey('staff-send-${record.id}'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  textStyle: Theme.of(context).textTheme.labelLarge,
                ),
                onPressed: busy || !complete ? null : onSend,
                icon: const Icon(Icons.send_outlined),
                label: Text(context.l10n.staffSendResponse),
              ),
            ),
          ] else
            Text(
              record.status == 'responded' ? context.l10n.staffSent : context.l10n.staffInactive,
              style: TextStyle(color: context.palette.textSecondary),
            ),
        ],
      ),
    );
  }
}
