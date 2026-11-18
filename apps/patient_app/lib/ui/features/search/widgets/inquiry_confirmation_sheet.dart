import 'package:flutter/material.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// Final review only. Closing the sheet never creates an inquiry.
Future<bool> showInquiryConfirmationSheet({
  required BuildContext context,
  required List<InquiryMedicineItem> medicineItems,
  required InquiryPharmacy pharmacy,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: true,
      enableDrag: true,
      builder: (context) => SizedBox(
        height:
            MediaQuery.sizeOf(context).height *
            (MediaQuery.textScalerOf(context).scale(16) > 24 ? .78 : .58),
        child: InquiryConfirmationSheet(medicineItems: medicineItems, pharmacy: pharmacy),
      ),
    ) ??
    false;

class InquiryConfirmationSheet extends StatefulWidget {
  const InquiryConfirmationSheet({
    super.key,
    required this.medicineItems,
    required this.pharmacy,
  });
  final List<InquiryMedicineItem> medicineItems;
  final InquiryPharmacy pharmacy;

  @override
  State<InquiryConfirmationSheet> createState() => _InquiryConfirmationSheetState();
}

class _InquiryConfirmationSheetState extends State<InquiryConfirmationSheet> {
  bool _closing = false;
  void _finish(bool confirmed) {
    if (_closing) return;
    setState(() => _closing = true);
    Navigator.of(context).pop(confirmed);
  }

  @override
  Widget build(BuildContext context) {
    final medicineItems = widget.medicineItems, pharmacy = widget.pharmacy;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                key: const Key('inquiry-confirmation-details'),
                children: [
                  Text('문의 내용을 확인해 주세요', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    '선택한 약국과 정확한 제품·함량을 확인한 뒤 보내 주세요.',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.palette.surfaceMuted,
                      borderRadius: YakriRadius.mdAll,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('선택한 약국', style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 6),
                        Text(pharmacy.displayName, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(pharmacy.address),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '문의할 약품 ${medicineItems.length}개',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  for (final item in medicineItems)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(item.displayName),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    '약품 정보만 전달하며 처방전 원본·정확한 위치는 약국에 보내지 않아요.',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('confirm-inquiry-send'),
              onPressed:
                  _closing ||
                      medicineItems.isEmpty ||
                      medicineItems.any((item) => item.productCode?.trim().isNotEmpty != true)
                  ? null
                  : () => _finish(true),
              icon: const Icon(Icons.send_outlined),
              label: const Text('문의 보내기'),
            ),
            TextButton(
              onPressed: _closing ? null : () => _finish(false),
              child: const Text('지도에서 다시 확인'),
            ),
          ],
        ),
      ),
    );
  }
}
