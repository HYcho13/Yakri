import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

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
    final inactive = record.status == 'cancelled' || !record.expiresAt.isAfter(now);
    final label = switch (record.phaseAt(now)) {
      DemoInquiryPhase.waitingReceipt => '새 문의',
      DemoInquiryPhase.waitingResponse => '응답 대기',
      DemoInquiryPhase.responseReady => '응답 완료',
      DemoInquiryPhase.responseStale => '재확인 필요',
      DemoInquiryPhase.responseUnverified => '유효정보 확인 필요',
      DemoInquiryPhase.expired => '기한 만료',
      DemoInquiryPhase.cancelled => '취소됨',
      DemoInquiryPhase.unavailable => '상태 확인 필요',
    };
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
                '문의 ${record.id.length > 8 ? record.id.substring(0, 8) : record.id}',
                style: TextStyle(color: context.palette.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(record.pharmacyName, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            '약품 ${inquiry.medicineNames.length}개 · 응답 기한 ${DateFormat('MM.dd HH:mm').format(record.expiresAt.toLocal())}',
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final status in const {
                        'available': '확인됨',
                        'unavailable': '확인되지 않음',
                        'checking': '추가 확인 필요',
                      }.entries)
                        ChoiceChip(
                          key: ValueKey('staff-response-${record.id}-$i-${status.key}'),
                          label: Text(status.value),
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          selected: drafts[i] == status.key,
                          onSelected: busy || inactive ? null : (_) => onSelect(i, status.key),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            '${drafts.length}/${inquiry.medicineNames.length}개 품목 상태 선택 · 전체 선택 후 전송',
            style: TextStyle(color: context.palette.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 16),
          if (!inactive) ...[
            if (record.status == 'queued')
              OutlinedButton.icon(
                onPressed: busy ? null : onReceive,
                icon: const Icon(Icons.mark_email_read_outlined),
                label: const Text('문의 수신 확인'),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: ValueKey('staff-send-${record.id}'),
                onPressed:
                    busy ||
                        inquiry.medicineNames.isEmpty ||
                        drafts.length != inquiry.medicineNames.length
                    ? null
                    : onSend,
                icon: const Icon(Icons.send_outlined),
                label: const Text('사용자에게 응답 보내기'),
              ),
            ),
          ] else
            Text('취소되었거나 만료된 문의입니다.', style: TextStyle(color: context.palette.textSecondary)),
        ],
      ),
    );
  }
}
