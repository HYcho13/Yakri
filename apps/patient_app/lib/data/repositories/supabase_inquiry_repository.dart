// ignore_for_file: prefer_initializing_formals

import 'package:yakri_patient/data/services/pharmacy_coordinates.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_guide_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';

class InquiryResponseRows {
  const InquiryResponseRows({
    required this.responses,
    required this.targets,
    required this.items,
  });

  final List<Map<String, dynamic>> responses;
  final List<Map<String, dynamic>> targets;
  final List<Map<String, dynamic>> items;
}

abstract interface class InquiryRemoteDataSource {
  Future<Object?> invokeRpc(
    String functionName,
    Map<String, Object?> parameters,
  );

  Future<int> fetchTargetCount(String inquiryId);

  Future<InquiryResponseRows> fetchResponseRows(String inquiryId);
}

abstract interface class PharmacyDirectoryRemoteDataSource {
  Future<List<Map<String, dynamic>>> fetchDirectoryCoordinates(List<String> pharmacyIds);
}

class SupabaseInquiryRemoteDataSource
    implements InquiryRemoteDataSource, PharmacyDirectoryRemoteDataSource {
  const SupabaseInquiryRemoteDataSource(this._client);

  final SupabaseClient _client;

  @override
  Future<Object?> invokeRpc(
    String functionName,
    Map<String, Object?> parameters,
  ) => _client.rpc<Object?>(functionName, params: parameters);

  @override
  Future<int> fetchTargetCount(String inquiryId) async {
    final rows = await _client
        .from('inquiry_targets')
        .select('pharmacy_id')
        .eq('inquiry_id', inquiryId);
    return rows.length;
  }

  @override
  Future<InquiryResponseRows> fetchResponseRows(String inquiryId) async {
    final results = await Future.wait<List<Map<String, dynamic>>>([
      _fetchResponses(inquiryId),
      _fetchTargets(inquiryId),
      _fetchItems(inquiryId),
    ]);
    return InquiryResponseRows(
      responses: results[0],
      targets: results[1],
      items: results[2],
    );
  }

  @override
  Future<List<Map<String, dynamic>>> fetchDirectoryCoordinates(List<String> pharmacyIds) async {
    if (pharmacyIds.isEmpty) return [];
    final rows = await _client
        .from('pharmacies')
        .select('id, location')
        .inFilter('id', pharmacyIds);
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  Future<List<Map<String, dynamic>>> _fetchResponses(String inquiryId) async {
    final rows = await _client
        .from('pharmacy_responses')
        .select('id, inquiry_id, pharmacy_id, status, responded_at, expires_at')
        .eq('inquiry_id', inquiryId);
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  Future<List<Map<String, dynamic>>> _fetchTargets(String inquiryId) async {
    final rows = await _client
        .from('inquiry_targets')
        .select(
          'pharmacy_id, distance_meters, '
          'pharmacy:pharmacies(id, display_name, address, phone_number, location)',
        )
        .eq('inquiry_id', inquiryId);
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  Future<List<Map<String, dynamic>>> _fetchItems(String inquiryId) async {
    final rows = await _client
        .from('pharmacy_response_items')
        .select(
          'response_id, inquiry_item_id, status, '
          'consultation_candidate_product_code, '
          'consultation_candidate_display_name',
        )
        .eq('inquiry_id', inquiryId)
        .order('inquiry_item_id');
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }
}

class SupabaseInquiryRepository
    implements
        InquiryRepository,
        PharmacyDirectoryRepository,
        RealtimeInquiryRepository,
        InquiryHistoryRepository,
        PatientFollowupRepository,
        PharmacyGuideRepository {
  const SupabaseInquiryRepository(
    this._dataSource, {
    Stream<void> Function(String inquiryId)? responseChanges,
    Future<List<InquiryHistoryEntry>> Function()? historyLoader,
  }) : _responseChanges = responseChanges,
       _historyLoader = historyLoader;

  factory SupabaseInquiryRepository.fromClient(SupabaseClient client) => SupabaseInquiryRepository(
    SupabaseInquiryRemoteDataSource(client),
    responseChanges: (inquiryId) => _watchResponseChanges(
      client,
      inquiryId,
    ),
    historyLoader: () => _fetchOwnHistory(client),
  );

  final InquiryRemoteDataSource _dataSource;
  final Stream<void> Function(String inquiryId)? _responseChanges;
  final Future<List<InquiryHistoryEntry>> Function()? _historyLoader;

  @override
  Future<List<PharmacyGuideRecord>> lookupPharmacyGuide(
    String pharmacyName, {
    String? productCode,
  }) async {
    final response = await _dataSource.invokeRpc('pharmacy_guide_lookup', {
      'pharmacy_name': pharmacyName,
      'product_code': productCode,
    });
    return [
      for (final row in response as List)
        PharmacyGuideRecord.fromJson(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<List<InquiryPharmacy>> fetchNearbyDirectory({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async {
    try {
      final result = await _dataSource.invokeRpc('list_nearby_participating_pharmacies', {
        'requested_latitude': location.latitude,
        'requested_longitude': location.longitude,
        'requested_radius_meters': radiusMeters,
        'result_limit': 50,
      });
      final rows = (result as List).map((row) => Map<String, dynamic>.from(row as Map)).toList();
      final coordinateSource = _dataSource;
      if (coordinateSource is! PharmacyDirectoryRemoteDataSource) {
        throw const InquiryRepositoryException('약국 위치 정보를 불러올 수 없어요.');
      }
      final locations = await (coordinateSource as PharmacyDirectoryRemoteDataSource)
          .fetchDirectoryCoordinates([
            for (final row in rows) row['pharmacy_id'] as String,
          ]);
      final coordinates = {
        for (final row in locations)
          row['id'] as String: decodePharmacyCoordinates(row['location']),
      };
      return List.unmodifiable([
        for (final row in rows)
          InquiryPharmacy(
            id: row['pharmacy_id'] as String,
            displayName: row['display_name'] as String,
            address: row['address'] as String,
            phoneNumber: row['phone_number'] as String?,
            distanceMeters: (row['distance_meters'] as num).toInt(),
            latitude: coordinates[row['pharmacy_id']]?.latitude,
            longitude: coordinates[row['pharmacy_id']]?.longitude,
          ),
      ]);
    } catch (_) {
      throw const InquiryRepositoryException('주변 약국 위치를 불러오지 못했어요. 연결을 확인하고 다시 시도해 주세요.');
    }
  }

  @override
  Future<void> submitResponseFeedback({
    required String responseId,
    required String reason,
    String? memo,
  }) async {
    try {
      await _dataSource.invokeRpc('submit_response_feedback', {
        'target_response_id': responseId,
        'feedback_reason': reason,
        'feedback_memo': memo,
      });
    } catch (_) {
      throw const InquiryRepositoryException(
        '신고 내용을 보내지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  @override
  Future<void> planVisit({
    required String responseId,
    required int afterMinutes,
  }) async {
    try {
      await _dataSource.invokeRpc('plan_own_pharmacy_visit', {
        'target_response_id': responseId,
        'visit_after_minutes': afterMinutes,
      });
    } catch (_) {
      throw const InquiryRepositoryException(
        '방문 준비를 동기화하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  @override
  Future<void> finishVisit({
    required String responseId,
    required bool completed,
  }) async {
    try {
      await _dataSource.invokeRpc('finish_own_pharmacy_visit', {
        'target_response_id': responseId,
        'visit_status': completed ? 'completed' : 'cancelled',
      });
    } catch (_) {
      throw const InquiryRepositoryException(
        '방문 상태를 동기화하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  @override
  Future<List<InquiryHistoryEntry>> fetchOwnInquiryHistory() async {
    try {
      return await (_historyLoader?.call() ?? Future.value(const []));
    } catch (_) {
      throw const InquiryRepositoryException(
        '문의 기록을 불러오지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  @override
  Stream<void> watchResponseChanges(String inquiryId) =>
      _responseChanges?.call(inquiryId) ?? const Stream<void>.empty();

  @override
  Future<int> countNearbyParticipatingPharmacies({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async {
    try {
      final result = await _dataSource.invokeRpc(
        'count_nearby_participating_pharmacies',
        _locationParameters(location, radiusMeters),
      );
      if (result case final num count) return count.toInt();
      throw const FormatException('Nearby pharmacy count is not numeric');
    } catch (_) {
      throw const InquiryRepositoryException(
        '주변 참여 약국 수를 확인하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  @override
  Future<InquiryRecord> createInquiry(InquiryDraft draft) async {
    try {
      final result = await _dataSource.invokeRpc('create_pharmacy_inquiry', {
        'medicine_items': [
          for (final item in draft.medicineItems) item.toRpcMap(),
        ],
        ..._locationParameters(draft.location, draft.radiusMeters),
      });
      final row = _singleRow(result);
      final targetCount = await _dataSource.fetchTargetCount(row['id'] as String);
      return InquiryRecord.fromMap(row, targetCount: targetCount);
    } catch (_) {
      throw const InquiryRepositoryException(
        '약국 문의를 전송하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  @override
  Future<InquiryRecord> cancelInquiry(String inquiryId) async {
    try {
      final result = await _dataSource.invokeRpc('cancel_own_inquiry', {
        'target_inquiry_id': inquiryId,
      });
      final row = _singleRow(result);
      final targetCount = await _dataSource.fetchTargetCount(inquiryId);
      return InquiryRecord.fromMap(row, targetCount: targetCount);
    } catch (_) {
      throw const InquiryRepositoryException(
        '문의를 취소하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  @override
  Future<List<PharmacyInquiryResponse>> fetchResponses(
    String inquiryId,
  ) async {
    try {
      final rows = await _dataSource.fetchResponseRows(inquiryId);
      final targets = <String, InquiryPharmacy>{
        for (final row in rows.targets) row['pharmacy_id'] as String: _pharmacyFromTarget(row),
      };
      final items = <String, List<PharmacyInquiryResponseItem>>{};
      for (final row in rows.items) {
        items
            .putIfAbsent(row['response_id'] as String, () => [])
            .add(PharmacyInquiryResponseItem.fromMap(row));
      }

      final responses =
          [
            for (final row in rows.responses)
              PharmacyInquiryResponse(
                id: row['id'] as String,
                inquiryId: row['inquiry_id'] as String,
                pharmacy: targets[row['pharmacy_id'] as String]!,
                status: PharmacyInquiryResponseStatus.fromDatabaseValue(
                  row['status'] as String,
                ),
                respondedAt: DateTime.parse(row['responded_at'] as String),
                expiresAt: DateTime.parse(row['expires_at'] as String),
                items: items[row['id'] as String] ?? const [],
              ),
          ]..sort((left, right) {
            final distance = left.pharmacy.distanceMeters.compareTo(
              right.pharmacy.distanceMeters,
            );
            return distance != 0
                ? distance
                : left.pharmacy.displayName.compareTo(right.pharmacy.displayName);
          });
      return List.unmodifiable(responses);
    } catch (_) {
      throw const InquiryRepositoryException(
        '약국 응답을 불러오지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    }
  }

  static Map<String, Object?> _locationParameters(
    EphemeralLocation location,
    int radiusMeters,
  ) => {
    'requested_latitude': location.latitude,
    'requested_longitude': location.longitude,
    'requested_radius_meters': radiusMeters,
  };

  static Map<String, dynamic> _singleRow(Object? result) => switch (result) {
    final Map<dynamic, dynamic> row => Map<String, dynamic>.from(row),
    final List<dynamic> rows when rows.length == 1 => Map<String, dynamic>.from(rows.single as Map),
    _ => throw const FormatException('RPC did not return exactly one row'),
  };

  static InquiryPharmacy _pharmacyFromTarget(Map<String, dynamic> row) {
    final pharmacy = Map<String, dynamic>.from(row['pharmacy'] as Map);
    final coordinates = decodePharmacyCoordinates(pharmacy['location']);
    return InquiryPharmacy(
      id: pharmacy['id'] as String,
      displayName: pharmacy['display_name'] as String,
      address: pharmacy['address'] as String,
      phoneNumber: pharmacy['phone_number'] as String?,
      latitude: coordinates?.latitude,
      longitude: coordinates?.longitude,
      distanceMeters: row['distance_meters'] as int,
    );
  }

  static Future<List<InquiryHistoryEntry>> _fetchOwnHistory(
    SupabaseClient client,
  ) async {
    final inquiryRows = await client
        .from('inquiries')
        .select('id, status, radius_meters, created_at, expires_at, closed_at')
        .order('created_at', ascending: false)
        .limit(50);
    if (inquiryRows.isEmpty) return const [];
    final ids = [for (final row in inquiryRows) row['id'] as String];
    final results = await Future.wait([
      client
          .from('inquiry_items')
          .select(
            'inquiry_id, item_position, display_name, product_code, '
            'ingredient_code, dosage_form, strength',
          )
          .inFilter('inquiry_id', ids)
          .order('item_position'),
      client.from('inquiry_targets').select('inquiry_id').inFilter('inquiry_id', ids),
    ]);
    final itemsByInquiry = <String, List<InquiryMedicineItem>>{};
    for (final row in results[0]) {
      itemsByInquiry
          .putIfAbsent(row['inquiry_id'] as String, () => [])
          .add(
            InquiryMedicineItem(
              displayName: row['display_name'] as String,
              productCode: row['product_code'] as String?,
              ingredientCode: row['ingredient_code'] as String?,
              dosageForm: row['dosage_form'] as String?,
              strength: row['strength'] as String?,
            ),
          );
    }
    final targetCounts = <String, int>{};
    for (final row in results[1]) {
      final id = row['inquiry_id'] as String;
      targetCounts[id] = (targetCounts[id] ?? 0) + 1;
    }
    return [
      for (final row in inquiryRows)
        InquiryHistoryEntry(
          record: InquiryRecord.fromMap(
            Map<String, dynamic>.from(row),
            targetCount: targetCounts[row['id'] as String] ?? 0,
          ),
          medicineItems: itemsByInquiry[row['id'] as String] ?? const [],
        ),
    ];
  }

  static Stream<void> _watchResponseChanges(
    SupabaseClient client,
    String inquiryId,
  ) {
    late RealtimeChannel channel;
    return Stream<void>.multi((controller) {
      channel = client
          .channel('patient-inquiry-$inquiryId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'pharmacy_responses',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'inquiry_id',
              value: inquiryId,
            ),
            callback: (_) => controller.add(null),
          )
          .subscribe();
      controller.onCancel = () async {
        await channel.unsubscribe();
      };
    });
  }
}
