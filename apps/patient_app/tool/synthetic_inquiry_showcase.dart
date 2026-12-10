import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_auth_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';

import 'synthetic_showcase/demo_repository.dart';

void main() => runApp(
  MaterialApp(
    title: '약리 합성 시연',
    debugShowCheckedModeBanner: false,
    theme: YakriTheme.light,
    locale: const Locale('ko'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: const SyntheticShowcase(),
  ),
);

enum _Screen { patient, pharmacy, both }

class SyntheticShowcase extends StatefulWidget {
  const SyntheticShowcase({super.key});

  @override
  State<SyntheticShowcase> createState() => _SyntheticShowcaseState();
}

class _SyntheticShowcaseState extends State<SyntheticShowcase> {
  SyntheticDemoRepository _repository = SyntheticDemoRepository();
  _Screen _screen = _Screen.patient;
  bool _staffOpened = false;

  void _show(_Screen next) => setState(() {
    _screen = next;
    if (next != _Screen.patient) _staffOpened = true;
  });

  void _reset() => setState(() {
    final previous = _repository;
    _repository = SyntheticDemoRepository();
    WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    _screen = _Screen.patient;
    _staffOpened = false;
  });

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final supportsSplit = constraints.maxWidth >= 1050;
            final sideBySide = supportsSplit && _screen == _Screen.both;
            final patientVisible = sideBySide || _screen != _Screen.pharmacy;
            final pharmacyVisible = sideBySide || _screen == _Screen.pharmacy;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('합성 데이터 시연', style: Theme.of(context).textTheme.labelLarge),
                      ChoiceChip(
                        label: const Text('환자 앱'),
                        selected: !sideBySide && patientVisible,
                        onSelected: (_) => _show(_Screen.patient),
                      ),
                      ChoiceChip(
                        label: const Text('약국 단말기'),
                        selected: !sideBySide && pharmacyVisible,
                        onSelected: (_) => _show(_Screen.pharmacy),
                      ),
                      if (supportsSplit)
                        ChoiceChip(
                          label: const Text('동시 시연'),
                          selected: sideBySide,
                          onSelected: (_) => _show(_Screen.both),
                        ),
                      TextButton(onPressed: _reset, child: const Text('시연 초기화')),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        right: sideBySide ? constraints.maxWidth - 392 : 0,
                        child: Offstage(
                          offstage: !patientVisible,
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 430),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: YakriRadius.lgAll,
                                  border: Border.all(color: colors.outlineVariant),
                                ),
                                child: ClipRRect(
                                  borderRadius: YakriRadius.lgAll,
                                  child: Navigator(
                                    key: ObjectKey(_repository),
                                    onGenerateRoute: (_) => MaterialPageRoute<void>(
                                      builder: (_) => _PatientPane(repository: _repository),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_staffOpened)
                        Positioned.fill(
                          left: sideBySide ? 404 : 0,
                          child: Offstage(
                            offstage: !pharmacyVisible,
                            child: Navigator(
                              onGenerateRoute: (_) => MaterialPageRoute<void>(
                                builder: (_) => StaffWorkspaceScreen(
                                  repository: _repository,
                                  onSignOut: () async => _show(_Screen.patient),
                                  onPatientMode: () => _show(_Screen.patient),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PatientPane extends StatefulWidget {
  const _PatientPane({required this.repository});
  final SyntheticDemoRepository repository;

  @override
  State<_PatientPane> createState() => _PatientPaneState();
}

class _PatientPaneState extends State<_PatientPane> {
  MedicineCatalogItem _medicine = SyntheticDemoRepository.catalog.first;

  Future<void> _chooseMedicine() async {
    final selected = await Navigator.of(context).push<MedicineCatalogItem>(
      MaterialPageRoute(
        builder: (_) => MedicineSearchScreen(
          repository: MockPharmacyRepository(),
          authRepository: const UnavailableAuthRepository(),
          agreementRepository: const UnavailableAgreementRepository(),
          medicineCatalogRepository: widget.repository,
          initialMedicine: '타이레놀',
          selectionOnly: true,
        ),
      ),
    );
    if (mounted && selected != null) setState(() => _medicine = selected);
  }

  @override
  Widget build(BuildContext context) {
    final repository = widget.repository;
    final medicine = _medicine;
    return Column(
      children: [
        ListenableBuilder(
          listenable: repository,
          builder: (context, _) => Wrap(
            children: [
              TextButton(
                onPressed: repository.hasInquiries ? null : _chooseMedicine,
                child: const Text('약품 검색'),
              ),
              TextButton(
                onPressed: repository.hasFreshReply ? repository.expireLastReply : null,
                child: const Text('응답 만료 미리보기'),
              ),
            ],
          ),
        ),
        Expanded(
          child: DemoInquiryScreen(
            key: ValueKey(medicine.productCode),
            repository: repository,
            draft: InquiryDraft(
              medicineItems: [
                InquiryMedicineItem(
                  displayName: medicine.displayName,
                  productCode: medicine.productCode,
                  strength: medicine.strength,
                ),
              ],
              radiusMeters: 1000,
              location: const EphemeralLocation(latitude: 0, longitude: 0),
            ),
            pharmacies: const [SyntheticDemoRepository.pharmacy],
            initialPharmacyId: SyntheticDemoRepository.pharmacy.id,
          ),
        ),
      ],
    );
  }
}
