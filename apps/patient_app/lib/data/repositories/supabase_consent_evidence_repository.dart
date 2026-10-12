import 'dart:convert';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/consent_evidence_repository.dart';

class SupabaseConsentEvidenceRepository implements ConsentEvidenceRepository {
  SupabaseConsentEvidenceRepository(this._client) : _ownerId = _client.auth.currentUser?.id;
  final String? _ownerId;
  final SupabaseClient _client;
  Future<Map<String, dynamic>> _request(Map<String, dynamic> body) async {
    final session = _client.auth.currentSession;
    if (session == null || session.user.id != _ownerId) {
      throw const ConsentEvidenceException('authentication_required');
    }
    try {
      final result = await _client.functions.invoke(
        'consent-evidence',
        body: body,
        headers: {'Authorization': 'Bearer ${session.accessToken}'},
      );
      if (_client.auth.currentUser?.id != session.user.id) {
        throw const ConsentEvidenceException('authentication_required');
      }
      if (result.data is! Map) throw const ConsentEvidenceException('evidence_unavailable');
      return Map<String, dynamic>.from(result.data as Map);
    } on FunctionException catch (error) {
      final details = error.details;
      throw ConsentEvidenceException(
        details is Map
            ? details['code'] as String? ?? 'evidence_unavailable'
            : 'evidence_unavailable',
      );
    } on ConsentEvidenceException {
      rethrow;
    } catch (_) {
      throw const ConsentEvidenceException('evidence_unavailable');
    }
  }

  @override
  Future<ConsentManifest> manifest() async =>
      ConsentManifest.fromJson(await _request({'action': 'manifest'}));
  @override
  Future<List<ConsentReceipt>> list() async =>
      ((await _request({'action': 'list'}))['receipts'] as List)
          .map((e) => ConsentReceipt.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
  @override
  Future<ConsentReceipt> save({
    required String requestId,
    required ConsentManifest manifest,
    required bool acceptedTerms,
    required bool acceptedPrivacy,
    required bool acceptedStorage,
    Uint8List? png,
  }) async {
    if (!acceptedTerms || !acceptedPrivacy || acceptedStorage != (png != null)) {
      throw const ConsentEvidenceException('explicit_consent_required');
    }
    final result = await _request({
      'action': 'save',
      'request_id': requestId,
      'document_set_hash': manifest.hash,
      'accepted_terms': acceptedTerms,
      'accepted_privacy': acceptedPrivacy,
      'accepted_signature_storage': acceptedStorage,
      if (png != null) 'signature_png_base64': base64Encode(png),
    });
    return ConsentReceipt.fromJson(Map<String, dynamic>.from(result['receipt'] as Map));
  }

  @override
  Future<ConsentProof> read(String receiptId) async {
    final result = await _request({'action': 'read', 'receipt_id': receiptId});
    return ConsentProof(
      ConsentReceipt.fromJson(Map<String, dynamic>.from(result['receipt'] as Map)),
      result['signature_base64'] is String
          ? base64Decode(result['signature_base64'] as String)
          : null,
    );
  }

  @override
  Future<void> deleteSignature(String receiptId) async {
    await _request({'action': 'delete_signature', 'receipt_id': receiptId});
  }
}
