import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/services/staff_push/firebase_staff_push_source.dart';
import 'package:yakri_patient/data/services/staff_push/staff_push_manager.dart';

// One manager per client keeps logout, token refresh and screen changes
// serialized throughout the authenticated application's lifetime.
final _managers = Expando<StaffPushManager>('yakri-staff-push');
StaffPushManager staffPushManagerFor(SupabaseClient client) =>
    _managers[client] ??= StaffPushManager(
      source: const FirebaseStaffPushSource(),
      gateway: SupabaseStaffPushGateway(client),
    );
