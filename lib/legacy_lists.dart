import 'package:shared_preferences/shared_preferences.dart';

const _pending = 'legacyListImportPending';

// Only pre-PowerSync installs need a migration. An empty database can also
// mean the user deliberately cleared both lists or signed out.
Future<bool> beginLegacyImport(
  SharedPreferences prefs, {
  required bool existingDatabase,
}) async {
  final pending = prefs.getBool(_pending);
  if (pending != null) return pending;
  if (existingDatabase) return false;
  // Record the intent before creating the new database. If startup is
  // interrupted, the next launch retries the transaction on an empty store.
  await prefs.setBool(_pending, true);
  return true;
}

Future<void> finishLegacyImport(SharedPreferences prefs) async {
  await prefs.setBool(_pending, false);
}

List<List<Object?>> legacyParameters(
  List<Map<String, Object?>> rows,
  String owner,
) {
  return rows
      .map<List<Object?>>(
        (row) => [
          row['id'],
          DateTime.fromMillisecondsSinceEpoch(
            row['time'] as int,
            isUtc: true,
          ).toIso8601String(),
          owner,
        ],
      )
      .toList();
}
