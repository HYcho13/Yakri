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
      DemoInquiryPhase.waitingReceipt => '담당자가 아직 문의를 확인하지 않았어요. 기다리기 어려우면 전화로 직접 확인할 수 있어요.',
      DemoInquiryPhase.waitingResponse => '문의 수신은 확인됐고, 품목별 답변을 기다리고 있어요. 급하면 전화로 직접 확인해 주세요.',
      DemoInquiryPhase.responseReady => '응답 시각과 품목별 상태를 확인해 주세요. 방문 전에는 약국에 전화로 다시 확인할 수 있어요.',
      DemoInquiryPhase.responseStale => '답변의 유효시간이 지났어요. 이전 답변을 현재 상태로 사용하지 말고 전화로 다시 확인해 주세요.',
      DemoInquiryPhase.responseUnverified => '답변의 유효시간을 확인할 수 없어요. 전화로 다시 확인해 주세요.',
      DemoInquiryPhase.expired => '문의 유효시간이 지났어요. 전화로 확인하거나 다른 약국을 선택해 새 문의를 보낼 수 있어요.',
      DemoInquiryPhase.cancelled => '이 문의는 취소됐어요. 다른 약국을 선택하거나 전화로 직접 확인할 수 있어요.',
      DemoInquiryPhase.unavailable => '문의 상태를 다시 확인해 주세요. 급하면 등록된 전화번호로 직접 확인할 수 있어요.',
    };
    return Card(
      key: const Key('inquiry-next-actions'),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('지금 할 수 있는 일', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(description),
            if (waiting && waitedMinutes != null) ...[
              const SizedBox(height: 8),
              Text(waitedMinutes == 0 ? '방금 접수한 문의예요.' : '접수 후 $waitedMinutes분 경과'),
            ],
            const SizedBox(height: 12),
            if (onCall != null) ...[
              Text('$pharmacyName · $phoneNumber'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('call-inquiry-pharmacy-button'),
                onPressed: onCall,
                icon: const Icon(Icons.phone_outlined),
                label: const Text('전화로 직접 확인'),
              ),
            ] else
              const Text('이 약국의 전화번호를 확인할 수 없어요.'),
            if (onChooseAnother != null) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('choose-another-inquiry-pharmacy-button'),
                onPressed: onChooseAnother,
                icon: const Icon(Icons.location_on_outlined),
                label: const Text('다른 약국 선택하기'),
              ),
              const Text('현재 문의 기록은 남아 있어요. 새 문의는 다른 약국을 직접 선택한 뒤 보내 주세요.'),
            ],
          ],
        ),
      ),
    );
  }
}
