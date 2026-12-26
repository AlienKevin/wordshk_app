import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshk/legacy_lists.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'existing PowerSync databases never reimport deliberately cleared rows',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(await beginLegacyImport(prefs, existingDatabase: true), isFalse);
    },
  );

  test(
    'interrupted legacy import retries until completed, then stays off',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(await beginLegacyImport(prefs, existingDatabase: false), isTrue);
      expect(await beginLegacyImport(prefs, existingDatabase: true), isTrue);
      await finishLegacyImport(prefs);
      expect(await beginLegacyImport(prefs, existingDatabase: true), isFalse);
      expect(await beginLegacyImport(prefs, existingDatabase: false), isFalse);
    },
  );

  test('legacy entry IDs and timestamps keep their values and order', () {
    final migrated = legacyParameters([
      {'id': 92338, 'time': 0},
      {'id': 100955, 'time': 1250},
    ], 'local');
    expect(migrated, [
      [92338, '1970-01-01T00:00:00.000Z', 'local'],
      [100955, '1970-01-01T00:00:01.250Z', 'local'],
    ]);
  });
}
