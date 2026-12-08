import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class CounterShadowRepository {
  Future<Map<String, Object?>> status(String pharmacyId, {bool? enabled});
  Future<Map<String, Object?>> evaluate(
    String pharmacyId,
    String inquiryId,
    List<int> positions,
    int threshold,
  );
}

class SupabaseCounterShadowRepository implements CounterShadowRepository {
  const SupabaseCounterShadowRepository(this.client);

  final SupabaseClient client;

  Future<Map<String, Object?>> _call(String name, Map<String, Object> arguments) async {
    final result = await client
        .rpc<Object?>(name, params: arguments)
        .timeout(const Duration(seconds: 15));
    if (result is! Map<String, Object?>) throw const FormatException('Invalid shadow result');
    return result;
  }

  @override
  Future<Map<String, Object?>> status(String pharmacyId, {bool? enabled}) =>
      _call('inventory_shadow_status', {
        'selected_pharmacy_id': pharmacyId,
        'enabled_value': ?enabled,
      });

  @override
  Future<Map<String, Object?>> evaluate(
    String pharmacyId,
    String inquiryId,
    List<int> positions,
    int threshold,
  ) => _call('inventory_shadow_trial', {
    'selected_pharmacy_id': pharmacyId,
    'target_inquiry_id': inquiryId,
    'allowed_positions': positions,
    'threshold': threshold,
  });
}
