import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/domain/models/required_agreements.dart';

class SupabaseAgreementRepository implements AgreementRepository {
  const SupabaseAgreementRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> hasAcceptedRequiredAgreements() async {
    final userId = _requireUserId();

    try {
      final rows = await _client
          .from('user_agreements')
          .select('document_type, document_version, withdrawn_at')
          .eq('user_id', userId);

      final acceptances = <AgreementAcceptance>[
        for (final row in rows)
          if (AgreementDocument.fromDatabaseValue(
                row['document_type'] as String,
              )
              case final document?)
            AgreementAcceptance(
              document: document,
              version: row['document_version'] as String,
              isWithdrawn: row['withdrawn_at'] != null,
            ),
      ];

      return RequiredAgreementVersions.areAccepted(acceptances);
    } on AgreementRepositoryException {
      rethrow;
    } catch (_) {
      throw const AgreementRepositoryException(
        '약관 동의 상태를 확인하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  @override
  Future<void> acceptRequiredAgreements() async {
    final userId = _requireUserId();

    try {
      await _client
          .from('user_agreements')
          .upsert(
            [
              for (final entry in RequiredAgreementVersions.values.entries)
                {
                  'user_id': userId,
                  'document_type': entry.key.databaseValue,
                  'document_version': entry.value,
                },
            ],
            onConflict: 'user_id,document_type,document_version',
            ignoreDuplicates: true,
          );
    } on AgreementRepositoryException {
      rethrow;
    } catch (_) {
      throw const AgreementRepositoryException(
        '약관 동의를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AgreementRepositoryException('로그인 후 약관에 동의해 주세요.');
    }
    return userId;
  }
}
