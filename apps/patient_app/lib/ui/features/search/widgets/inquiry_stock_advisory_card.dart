import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:yakri_patient/data/repositories/inquiry_stock_advisory_repository.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';

class InquiryStockAdvisoryCard extends StatelessWidget {
  const InquiryStockAdvisoryCard({required this.advisory, super.key});
  final InquiryStockAdvisory advisory;

  String _time(DateTime value) =>
      '${DateFormat('MM-dd HH:mm').format(value.toUtc().add(const Duration(hours: 9)))} KST';

  @override
  Widget build(BuildContext context) {
    final en = context.l10n.localeName.startsWith('en');
    final now = DateTime.now();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              en ? 'Published pharmacy information' : '약국 공개 정보',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (advisory.hours case final hours?)
              Text(en ? 'Regular hours · $hours' : '일반 영업시간 · $hours'),
            if (advisory.hoursConfirmedAt case final time?)
              Text(
                en
                    ? 'Hours confirmed · ${_time(time)}'
                    : '영업시간 확인 · ${_time(time)}',
              ),
            for (final item in advisory.items) ...[
              const SizedBox(height: 8),
              Text(item.name),
              Text(switch (item.statusAt(now)) {
                AdvisoryStockStatus.available =>
                  en ? 'Stock was recorded' : 'CSV 기록상 보유',
                AdvisoryStockStatus.zero =>
                  en ? 'Recorded stock was zero' : 'CSV 기록상 재고 0',
                AdvisoryStockStatus.unknown =>
                  en ? 'Stock needs confirmation' : '재고 확인 필요',
              }),
              if (item.recordedAt case final time?)
                Text(
                  en
                      ? 'Stock recorded · ${_time(time)}'
                      : '재고 기록 기준 · ${_time(time)}',
                ),
            ],
            const SizedBox(height: 8),
            Text(
              en
                  ? 'The pharmacy will confirm current stock. Check holiday hours before visiting.'
                  : '현재 재고는 약국 답변을 기다려 주세요. 방문 전 휴무 여부를 확인해 주세요.',
            ),
          ],
        ),
      ),
    );
  }
}
