import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';

class ProjectPharmacy {
  const ProjectPharmacy({required this.id, required this.name});
  final String id;
  final String name;
}

abstract interface class ProjectPharmacyRepository {
  Future<List<ProjectPharmacy>> listProjectPharmacies();
  Future<DemoInquiry> sendProject(List<InquiryMedicineItem> items, String pharmacyId);
}

/// Reuses the existing receipt/poll/cancel screen; virtual sends never use GPS.
class ProjectInquiryAdapter implements DemoInquiryRepository, DurableDemoReceipt {
  const ProjectInquiryAdapter(this.project, this.status);
  final ProjectPharmacyRepository project;
  final DemoInquiryRepository status;
  @override
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId) =>
      project.sendProject(draft.medicineItems, pharmacyId);
  @override
  Future<void> acknowledgeDemoReceipt(String inquiryId) async {
    final source = project;
    if (source is DurableDemoReceipt) {
      await (source as DurableDemoReceipt).acknowledgeDemoReceipt(inquiryId);
    }
  }

  @override
  Future<DemoInquiry> fetchDemo(String id) => status.fetchDemo(id);
  @override
  Future<DemoInquiry> cancelDemo(String id) => status.cancelDemo(id);
}
