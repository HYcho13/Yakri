import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/project_pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/features/search/widgets/project_pharmacy_action.dart';

class FakeProject implements ProjectPharmacyRepository {
  bool fail = false;
  @override
  Future<List<ProjectPharmacy>> listProjectPharmacies() async {
    if (fail) throw Exception();
    return const [ProjectPharmacy(id: 'generic-id', name: '임의 약국 이름')];
  }

  @override
  Future<DemoInquiry> sendProject(List<InquiryMedicineItem> items, String pharmacyId) async =>
      throw UnimplementedError();
}

void main() {
  testWidgets('selects arbitrary assigned pharmacy without location', (tester) async {
    final repo = FakeProject();
    ProjectPharmacy? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProjectPharmacyAction(repository: repo, onChoose: (p) => selected = p),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('임의 약국 이름'));
    expect(selected?.id, 'generic-id');
  });
  testWidgets('failed lookup retries without a fabricated pharmacy', (tester) async {
    final repo = FakeProject()..fail = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProjectPharmacyAction(repository: repo, onChoose: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    repo.fail = false;
    await tester.tap(find.text('연결된 약국 다시 확인'));
    await tester.pumpAndSettle();
    expect(find.text('임의 약국 이름'), findsOneWidget);
  });
}
