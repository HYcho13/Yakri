import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Only synthetic rehearsal state belongs here. Auth sessions never cross this bridge.
class PresentationRepository {
  PresentationRepository(this.preferences);
  final SharedPreferences preferences;

  String _key(Object? value) {
    final session = value is String ? value : 'rehearsal';
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(session)) {
      throw const FormatException('시연 이름을 확인해 주세요.');
    }
    return 'yakri.presentation.v1.$session';
  }

  Future<Map<String, Object?>> handle(Map<String, dynamic> request) async {
    switch (request['action']) {
      case 'presentation.load':
        final raw = preferences.getString(_key(request['session']));
        return {'state': raw == null ? null : jsonDecode(raw)};
      case 'presentation.save':
        final state = request['state'];
        if (state is! Map ||
            state['schema'] != 1 ||
            state['stock'] is! List ||
            state['inquiries'] is! List) {
          throw const FormatException('시연 자료 형식이 올바르지 않아요.');
        }
        final serialized = jsonEncode(state);
        if (serialized.length > 8 * 1024 * 1024) {
          throw const FormatException('시연 자료가 너무 커요. 초기화 후 다시 시도해 주세요.');
        }
        // This bridge accepts no arbitrary preference key or filesystem path.
        await preferences.setString(_key(request['session']), serialized);
        return {'saved': true};
      case 'presentation.pick':
        const type = XTypeGroup(
          label: '재고 엑셀·CSV',
          extensions: ['xlsx', 'xls', 'csv'],
          uniformTypeIdentifiers: [
            'org.openxmlformats.spreadsheetml.sheet',
            'com.microsoft.excel.xls',
            'public.comma-separated-values-text',
          ],
        );
        final file = await openFile(acceptedTypeGroups: [type]);
        if (file == null) return {};
        if (await file.length() > 5 * 1024 * 1024) {
          throw const FormatException('5MB 이하 파일을 선택해 주세요.');
        }
        return {'name': file.name, 'base64': base64Encode(await file.readAsBytes())};
      default:
        throw const FormatException('지원하지 않는 시연 작업이에요.');
    }
  }
}
