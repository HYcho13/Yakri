import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/data/repositories/presentation_repository.dart';

void main() {
  late PresentationRepository repository;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repository = PresentationRepository(await SharedPreferences.getInstance());
  });
  test('synthetic state persists only in its named rehearsal', () async {
    final state = {
      'schema': 1,
      'stock': <Object?>[],
      'inquiries': <Object?>[],
      'patient': {
        'prefs': {'theme': 'dark'},
      },
    };
    await repository.handle({'action': 'presentation.save', 'session': 'talk', 'state': state});
    expect(
      (await repository.handle({'action': 'presentation.load', 'session': 'talk'}))['state'],
      state,
    );
    expect(
      (await repository.handle({'action': 'presentation.load', 'session': 'other'}))['state'],
      isNull,
    );
  });
  test('invalid state, preference paths and unknown actions are rejected', () async {
    await expectLater(
      repository.handle({
        'action': 'presentation.save',
        'state': {'schema': 2},
      }),
      throwsFormatException,
    );
    await expectLater(
      repository.handle({'action': 'presentation.load', 'session': '../account'}),
      throwsFormatException,
    );
    await expectLater(repository.handle({'action': 'auth.save'}), throwsFormatException);
  });
}
