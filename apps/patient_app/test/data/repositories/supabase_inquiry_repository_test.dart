import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';

void main() {
  group('SupabaseInquiryRepository', () {
    test('public pharmacy positions remain available with zero inquiry members', () async {
      final source = _FakeInquiryRemoteDataSource(
        rpcResults: {
          'count_nearby_participating_pharmacies': 0,
          'list_nearby_participating_pharmacies': [
            {
              'pharmacy_id': 'public-pharmacy',
              'display_name': '공개 약국',
              'address': '공개 주소',
              'phone_number': null,
              'distance_meters': 210,
            },
          ],
        },
      );
      final repository = SupabaseInquiryRepository(source);
      const location = EphemeralLocation(latitude: 37.4, longitude: 126.9);
      expect(
        await repository.countNearbyParticipatingPharmacies(location: location, radiusMeters: 1000),
        0,
      );
      final entries = await repository.fetchNearbyDirectory(location: location, radiusMeters: 1000);
      expect(entries.single.displayName, '공개 약국');
      expect(entries.single.hasMapLocation, isTrue);
      expect(entries.single.latitude, closeTo(37.164166, 0.000001));
      expect(source.rpcCalls.last.parameters['result_limit'], 50);
    });

    test('counts nearby pharmacies with ephemeral coordinates', () async {
      final dataSource = _FakeInquiryRemoteDataSource(
        rpcResults: {'count_nearby_participating_pharmacies': 3},
      );
      final repository = SupabaseInquiryRepository(dataSource);

      final count = await repository.countNearbyParticipatingPharmacies(
        location: const EphemeralLocation(
          latitude: 37.5665,
          longitude: 126.978,
        ),
        radiusMeters: 2000,
      );

      expect(count, 3);
      expect(dataSource.rpcCalls.single.functionName, 'count_nearby_participating_pharmacies');
      expect(dataSource.rpcCalls.single.parameters, {
        'requested_latitude': 37.5665,
        'requested_longitude': 126.978,
        'requested_radius_meters': 2000,
      });
    });

    test('creates an inquiry with confirmed medicine fields only', () async {
      final dataSource = _FakeInquiryRemoteDataSource(
        rpcResults: {
          'create_pharmacy_inquiry': [_openInquiryRow()],
        },
        targetCount: 2,
      );
      final repository = SupabaseInquiryRepository(dataSource);

      final inquiry = await repository.createInquiry(
        InquiryDraft(
          medicineItems: const [
            InquiryMedicineItem(
              displayName: '테스트정 500mg',
              productCode: 'TEST-001',
              ingredientCode: 'ING-001',
              dosageForm: '정제',
              strength: '500mg',
            ),
            InquiryMedicineItem(displayName: '직접 입력 약품'),
          ],
          radiusMeters: 2000,
          location: const EphemeralLocation(
            latitude: 37.5665,
            longitude: 126.978,
          ),
        ),
      );

      expect(inquiry.id, 'inquiry-1');
      expect(inquiry.status, InquiryStatus.open);
      expect(inquiry.targetCount, 2);
      expect(dataSource.targetCountInquiryIds, ['inquiry-1']);
      expect(dataSource.rpcCalls.single.parameters['medicine_items'], [
        {
          'displayName': '테스트정 500mg',
          'productCode': 'TEST-001',
          'ingredientCode': 'ING-001',
          'dosageForm': '정제',
          'strength': '500mg',
        },
        {'displayName': '직접 입력 약품'},
      ]);
      expect(
        dataSource.rpcCalls.single.parameters.keys,
        isNot(contains('userLocation')),
      );
    });

    test('cancels an owned inquiry through the dedicated RPC', () async {
      final dataSource = _FakeInquiryRemoteDataSource(
        rpcResults: {
          'cancel_own_inquiry': {
            ..._openInquiryRow(),
            'status': 'cancelled',
            'closed_at': '2026-09-18T07:05:00Z',
          },
        },
        targetCount: 2,
      );
      final repository = SupabaseInquiryRepository(dataSource);

      final inquiry = await repository.cancelInquiry('inquiry-1');

      expect(inquiry.status, InquiryStatus.cancelled);
      expect(inquiry.closedAt, DateTime.parse('2026-09-18T07:05:00Z'));
      expect(dataSource.rpcCalls.single.functionName, 'cancel_own_inquiry');
      expect(dataSource.rpcCalls.single.parameters, {
        'target_inquiry_id': 'inquiry-1',
      });
    });

    test('submits feedback and synchronizes visit lifecycle through RPCs', () async {
      final dataSource = _FakeInquiryRemoteDataSource();
      final repository = SupabaseInquiryRepository(dataSource);

      await repository.submitResponseFeedback(
        responseId: 'response-1',
        reason: 'unavailable',
        memo: '현장 확인',
      );
      await repository.planVisit(
        responseId: 'response-1',
        afterMinutes: 20,
      );
      await repository.finishVisit(
        responseId: 'response-1',
        completed: true,
      );

      expect(
        dataSource.rpcCalls.map((call) => call.functionName),
        [
          'submit_response_feedback',
          'plan_own_pharmacy_visit',
          'finish_own_pharmacy_visit',
        ],
      );
      expect(dataSource.rpcCalls[0].parameters, {
        'target_response_id': 'response-1',
        'feedback_reason': 'unavailable',
        'feedback_memo': '현장 확인',
      });
      expect(dataSource.rpcCalls[1].parameters['visit_after_minutes'], 20);
      expect(dataSource.rpcCalls[2].parameters['visit_status'], 'completed');
    });

    test('joins response rows and returns objective distance order', () async {
      final dataSource = _FakeInquiryRemoteDataSource(
        responseRows: InquiryResponseRows(
          responses: [
            _responseRow(
              id: 'response-far',
              pharmacyId: 'pharmacy-far',
              status: 'checking',
            ),
            _responseRow(
              id: 'response-near',
              pharmacyId: 'pharmacy-near',
              status: 'all_available',
            ),
          ],
          targets: [
            _targetRow(
              pharmacyId: 'pharmacy-far',
              name: '먼약국',
              distanceMeters: 900,
            ),
            _targetRow(
              pharmacyId: 'pharmacy-near',
              name: '가까운약국',
              distanceMeters: 300,
            ),
          ],
          items: [
            {
              'response_id': 'response-near',
              'inquiry_item_id': 11,
              'status': 'available',
              'consultation_candidate_product_code': null,
              'consultation_candidate_display_name': null,
            },
          ],
        ),
      );
      final repository = SupabaseInquiryRepository(dataSource);

      final responses = await repository.fetchResponses('inquiry-1');

      expect(
        responses.map((response) => response.pharmacy.id),
        ['pharmacy-near', 'pharmacy-far'],
      );
      expect(
        responses.first.status,
        PharmacyInquiryResponseStatus.allAvailable,
      );
      expect(responses.first.items.single.inquiryItemId, 11);
      expect(responses.first.pharmacy.latitude, closeTo(37.164166, 0.000001));
      expect(responses.first.pharmacy.longitude, closeTo(127.0620078, 0.000001));
      expect(
        responses.first.items.single.status,
        InquiryItemResponseStatus.available,
      );
      expect(PharmacyInquiryResponse.sourceLabel, '약국 직접 응답');
    });

    test('maps remote failures to a user-safe repository error', () async {
      final dataSource = _FakeInquiryRemoteDataSource(
        error: StateError('database detail that must not reach the UI'),
      );
      final repository = SupabaseInquiryRepository(dataSource);

      expect(
        () => repository.cancelInquiry('inquiry-1'),
        throwsA(
          isA<InquiryRepositoryException>().having(
            (error) => error.message,
            'message',
            '문의를 취소하지 못했어요. 잠시 후 다시 시도해 주세요.',
          ),
        ),
      );
    });
  });
}

Map<String, dynamic> _openInquiryRow() => {
  'id': 'inquiry-1',
  'status': 'open',
  'radius_meters': 2000,
  'created_at': '2026-09-18T07:00:00Z',
  'expires_at': '2026-09-18T07:15:00Z',
  'closed_at': null,
};

Map<String, dynamic> _responseRow({
  required String id,
  required String pharmacyId,
  required String status,
}) => {
  'id': id,
  'inquiry_id': 'inquiry-1',
  'pharmacy_id': pharmacyId,
  'status': status,
  'responded_at': '2026-09-18T07:01:00Z',
  'expires_at': '2026-09-18T07:11:00Z',
};

Map<String, dynamic> _targetRow({
  required String pharmacyId,
  required String name,
  required int distanceMeters,
}) => {
  'pharmacy_id': pharmacyId,
  'distance_meters': distanceMeters,
  'pharmacy': {
    'id': pharmacyId,
    'display_name': name,
    'address': '서울특별시 테스트로',
    'phone_number': '02-0000-0000',
    'location': '0101000020E6100000344690EFF7C35F40BD8E386403954240',
  },
};

class _RpcCall {
  const _RpcCall(this.functionName, this.parameters);

  final String functionName;
  final Map<String, Object?> parameters;
}

class _FakeInquiryRemoteDataSource
    implements InquiryRemoteDataSource, PharmacyDirectoryRemoteDataSource {
  @override
  Future<List<Map<String, dynamic>>> fetchDirectoryCoordinates(List<String> ids) async => [
    for (final id in ids)
      {
        'id': id,
        'location': '0101000020E6100000344690EFF7C35F40BD8E386403954240',
      },
  ];
  _FakeInquiryRemoteDataSource({
    this.rpcResults = const {},
    this.targetCount = 0,
    this.responseRows = const InquiryResponseRows(
      responses: [],
      targets: [],
      items: [],
    ),
    this.error,
  });

  final Map<String, Object?> rpcResults;
  final int targetCount;
  final InquiryResponseRows responseRows;
  final Object? error;
  final List<_RpcCall> rpcCalls = [];
  final List<String> targetCountInquiryIds = [];

  @override
  Future<int> fetchTargetCount(String inquiryId) async {
    _throwIfNeeded();
    targetCountInquiryIds.add(inquiryId);
    return targetCount;
  }

  @override
  Future<InquiryResponseRows> fetchResponseRows(String inquiryId) async {
    _throwIfNeeded();
    return responseRows;
  }

  @override
  Future<Object?> invokeRpc(
    String functionName,
    Map<String, Object?> parameters,
  ) async {
    _throwIfNeeded();
    rpcCalls.add(_RpcCall(functionName, parameters));
    return rpcResults[functionName];
  }

  void _throwIfNeeded() {
    if (error case final value?) throw value;
  }
}
