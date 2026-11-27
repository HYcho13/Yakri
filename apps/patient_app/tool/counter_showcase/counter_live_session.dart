import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

/// Bridges the signed-in terminal to the existing staff repositories.
class CounterLiveSession {
  CounterLiveSession(this.auth, this.staff, this.userId, this.onExit);

  final AuthRepository auth;
  final StaffAccountRepository staff;
  final String userId;
  final Future<void> Function() onExit;
  final Map<String, InventoryPreview> _previews = {};
  bool _busy = false;
  bool _closed = false;

  bool get _active => !_closed && auth.currentUser?.id == userId;

  void close() {
    _closed = true;
    _previews.clear();
  }

  Future<Map<String, Object?>> handle(Object? request) async {
    if (request is! Map<Object?, Object?> || !_active || _busy) return {'error': '업무 세션을 확인해 주세요.'};
    _busy = true;
    final action = request['action'];
    try {
      if (action == 'exit') {
        await onExit();
        return {};
      }
      if (!(await staff.accountContext()).canRespond) {
        throw const StaffWorkspaceAccessException('담당자 업무 권한을 다시 확인해 주세요.');
      }
      _requireActive();
      final result = await _run(action, request);
      return _active ? result : {'error': '업무 세션이 종료되었어요.'};
    } on StaffWorkspaceAccessException catch (error) {
      _previews.clear();
      return {'accessChanged': true, 'error': error.message};
    } on InventoryException catch (error) {
      return {'error': error.message};
    } catch (_) {
      return {
        'error': switch (action) {
          'respond' || 'receive' => '처리 결과를 확인하지 못했어요. 문의 목록을 새로고침해 주세요.',
          'commit' => '반영 결과를 확인하지 못했어요. 최신 재고를 다시 조회해 주세요.',
          _ => '업무 정보를 불러오지 못했어요. 다시 시도해 주세요.',
        },
      };
    } finally {
      _busy = false;
    }
  }

  Future<Map<String, Object?>> _run(Object? action, Map<Object?, Object?> request) async {
    final provider = staff;
    final inventory = provider is PharmacyInventoryProvider
        ? (provider as PharmacyInventoryProvider).inventory
        : null;
    final pharmacyId = request['pharmacy'];
    if (action == 'scopes') {
      final staffPharmacies = await staff.pharmacies();
      _requireActive();
      final inventoryPharmacies = await inventory?.pharmacies() ?? [];
      return {
        'inquiries': [
          for (final pharmacy in staffPharmacies) {'id': pharmacy.id, 'name': pharmacy.name},
        ],
        'inventory': [
          for (final pharmacy in inventoryPharmacies) {'id': pharmacy.id, 'name': pharmacy.name},
        ],
      };
    }
    if (pharmacyId is! String || pharmacyId.isEmpty) throw StateError('Missing pharmacy');
    if (action == 'inquiries' ||
        action == 'receive' ||
        action == 'respond' ||
        action == 'referenceStock') {
      final pharmacies = await staff.pharmacies();
      if (!pharmacies.any((pharmacy) => pharmacy.id == pharmacyId)) {
        throw const StaffWorkspaceAccessException('선택한 약국의 업무 권한을 다시 확인해 주세요.');
      }
      _requireActive();
      final inquiries = await staff.inquiries(pharmacyId);
      if (action == 'inquiries') {
        final now = DateTime.now();
        return {
          'rows': [
            for (final inquiry in inquiries)
              {
                'id': inquiry.record.id,
                'phase': inquiry.record.phaseAt(now).name,
                'created': inquiry.record.createdAt?.toLocal().toIso8601String(),
                'expires': inquiry.record.expiresAt.toUtc().toIso8601String(),
                'responseExpires': inquiry.record.responseExpiresAt?.toUtc().toIso8601String(),
                'medicines': inquiry.medicineNames,
                'responses': [
                  for (final item in inquiry.record.responses) demoResponseLabel(item.status),
                ],
              },
          ],
        };
      }
      final inquiry = inquiries.firstWhere((item) => item.record.id == request['id']);
      final phase = inquiry.record.phaseAt(DateTime.now());
      _requireActive();
      if (action == 'referenceStock') {
        final scopes = await inventory?.pharmacies() ?? [];
        if (inventory == null || !scopes.any((pharmacy) => pharmacy.id == pharmacyId)) {
          return {'allowed': false, 'rows': []};
        }
        _requireActive();
        final codes = inquiry.medicineCodes
            .whereType<String>()
            .where((code) => code.isNotEmpty)
            .toSet();
        final snapshots = await Future.wait([
          for (final code in codes) inventory.list(pharmacyId, search: code),
        ]);
        final byCode = {
          for (final (index, code) in codes.indexed)
            for (final item in snapshots[index].rows)
              if (item.code == code) code: item,
        };
        return {
          'allowed': true,
          'rows': [
            for (final index in Iterable<int>.generate(inquiry.medicineNames.length))
              if (byCode[index < inquiry.medicineCodes.length ? inquiry.medicineCodes[index] : null]
                  case final item? when item.name == inquiry.medicineNames[index])
                _item(item)
              else
                null,
          ],
        };
      }
      if (action == 'receive' && phase == DemoInquiryPhase.waitingReceipt) {
        await staff.receive(inquiry.record.id);
        return {};
      }
      final statuses = request['statuses'];
      const allowed = {'available', 'unavailable', 'consultation_possible', 'checking'};
      if (action == 'respond' &&
          phase == DemoInquiryPhase.waitingResponse &&
          statuses is List &&
          statuses.isNotEmpty &&
          statuses.length == inquiry.medicineNames.length &&
          statuses.every((status) => status is String && allowed.contains(status))) {
        await staff.respond(inquiry.record.id, statuses.cast<String>());
        return {};
      }
      throw StateError('Invalid inquiry action');
    }
    if (inventory == null || !{'inventory', 'preview', 'commit', 'discard'}.contains(action)) {
      throw StateError('Invalid inventory action');
    }
    final pharmacies = await inventory.pharmacies();
    if (!pharmacies.any((pharmacy) => pharmacy.id == pharmacyId)) throw StateError('Scope');
    _requireActive();
    switch (action) {
      case 'inventory':
        final search = request['search'];
        final offset = request['offset'];
        if (search is! String || search.length > 100 || offset is! int || offset < 0) {
          throw StateError('Invalid inventory query');
        }
        final page = await inventory.list(pharmacyId, search: search, offset: offset);
        return {'rows': page.rows.map(_item).toList(), 'total': page.total};
      case 'preview':
        _previews.remove(pharmacyId);
        final preview = await inventory.pickCsv(pharmacyId);
        _requireActive();
        if (preview == null) return {'cancelled': true};
        _previews[pharmacyId] = preview;
        return {
          'rows': preview.rows.map(_item).toList(),
          'errors': preview.errors,
          'canCommit': preview.canCommit,
        };
      case 'discard':
        _previews.remove(pharmacyId);
        return {};
      case 'commit':
        if (request['confirmed'] != true) throw StateError('Confirmation required');
        final preview = _previews.remove(pharmacyId);
        if (preview == null || !preview.canCommit) throw StateError('Missing preview');
        final result = await inventory.commit(preview.batchId!);
        return {'message': result.message};
      default:
        throw StateError('Unknown action');
    }
  }

  void _requireActive() {
    if (!_active) throw StateError('Session ended');
  }

  Map<String, Object?> _item(InventoryItem item) => {
    'code': item.code,
    'name': item.name,
    'quantity': item.quantity,
    'unit': item.unit,
    'asOf': item.asOf.toLocal().toIso8601String(),
    'stale': item.stale,
    'source': item.source,
  };
}
