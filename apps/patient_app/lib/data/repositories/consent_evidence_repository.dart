import 'dart:typed_data';

class ConsentDocument {
  const ConsentDocument({
    required this.type,
    required this.version,
    required this.title,
    required this.body,
  });
  factory ConsentDocument.fromJson(Map<String, dynamic> json) => ConsentDocument(
    type: json['type'] as String,
    version: json['version'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
  );
  final String type, version, title, body;
}

class ConsentManifest {
  const ConsentManifest({required this.hash, required this.documents});
  factory ConsentManifest.fromJson(Map<String, dynamic> json) => ConsentManifest(
    hash: json['document_set_hash'] as String,
    documents: (json['documents'] as List)
        .map((e) => ConsentDocument.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
  final String hash;
  final List<ConsentDocument> documents;
}

class ConsentAgreementEvent {
  const ConsentAgreementEvent({
    required this.documentType,
    required this.version,
    required this.action,
    required this.source,
    required this.at,
  });
  factory ConsentAgreementEvent.fromJson(Map<String, dynamic> json) => ConsentAgreementEvent(
    documentType: json['document_type'] as String,
    version: json['document_version'] as String,
    action: json['action'] as String,
    source: json['source'] as String,
    at: DateTime.parse(json['occurred_at'] as String),
  );
  final String documentType, version, action, source;
  final DateTime at;
}

class ConsentReceipt {
  const ConsentReceipt({
    required this.id,
    required this.documentHash,
    required this.method,
    required this.receivedAt,
    this.deletedAt,
    this.documents = const [],
    this.events = const [],
  });
  factory ConsentReceipt.fromJson(Map<String, dynamic> json) => ConsentReceipt(
    id: json['id'] as String,
    documentHash: json['document_set_hash'] as String,
    method: json['method'] as String,
    receivedAt: DateTime.parse(json['received_at'] as String),
    deletedAt: DateTime.tryParse(json['signature_deleted_at'] as String? ?? ''),
    events: (json['agreement_events'] as List? ?? [])
        .map((e) => ConsentAgreementEvent.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    documents: (json['documents'] as List? ?? [])
        .map((e) => ConsentDocument.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
  final String id, documentHash, method;
  final DateTime receivedAt;
  final DateTime? deletedAt;
  final List<ConsentDocument> documents;
  final List<ConsentAgreementEvent> events;
  bool get hasSignature => method == 'handwritten' && deletedAt == null;
}

class ConsentProof {
  const ConsentProof(this.receipt, this.png);
  final ConsentReceipt receipt;
  final Uint8List? png;
}

abstract interface class ConsentEvidenceRepository {
  Future<ConsentManifest> manifest();
  Future<List<ConsentReceipt>> list();
  Future<ConsentReceipt> save({
    required String requestId,
    required ConsentManifest manifest,
    required bool acceptedTerms,
    required bool acceptedPrivacy,
    required bool acceptedStorage,
    Uint8List? png,
  });
  Future<ConsentProof> read(String receiptId);
  Future<void> deleteSignature(String receiptId);
}

abstract interface class ConsentEvidenceProvider {
  ConsentEvidenceRepository get consentEvidence;
}

class ConsentEvidenceException implements Exception {
  const ConsentEvidenceException(this.code);
  final String code;
}
