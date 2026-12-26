import 'dart:io';
import 'dart:math' show min;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

// Match the bundled asset, including its build number. A code-only patch
// can ship the same dictionary as an earlier release.
const bundledDictionaryVersion = '3.5.0+35';

Future<bool> _isCurrent(File file) async {
  if (!await file.exists()) return false;
  try {
    final db = await openReadOnlyDatabase(file.path, singleInstance: false);
    try {
      final metadata = await db.query(
        'rich_dict_metadata',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['version'],
        limit: 1,
      );
      if (metadata.isEmpty ||
          metadata.first['value'] != bundledDictionaryVersion) {
        return false;
      }
      // The public 3.5.0 APK used separate variant_index_trad and
      // variant_index_simp tables under this same version string. Rust now
      // reads a single index. Never let a matching version hide the old layout.
      final variants = await db.rawQuery("PRAGMA table_info('variant_index')");
      final columns = variants.map((column) => column['name']).toSet();
      if (!columns.containsAll({'char', 'entry_ids'})) return false;
      // A truncated copy can still contain a readable metadata table.
      final pages = Sqflite.firstIntValue(
        await db.rawQuery('PRAGMA page_count'),
      );
      final bytes = Sqflite.firstIntValue(
        await db.rawQuery('PRAGMA page_size'),
      );
      return pages != null &&
          bytes != null &&
          await file.length() == pages * bytes;
    } finally {
      await db.close();
    }
  } on DatabaseException {
    return false;
  } on FileSystemException {
    return false;
  }
}

Stream<List<int>> _assetChunks() async* {
  final bytes = await rootBundle.load('assets/dict.db.gz');
  const chunkSize = 64 * 1024;
  for (var offset = 0; offset < bytes.lengthInBytes; offset += chunkSize) {
    yield Uint8List.sublistView(
      bytes,
      offset,
      min(offset + chunkSize, bytes.lengthInBytes),
    );
  }
}

/// Stream the database to a sibling file so interruption cannot leave a
/// partially written dictionary at the live path. No user data is stored here.
Future<void> prepareDictionary(
  File file, {
  Future<bool> Function(File) isCurrent = _isCurrent,
  Stream<List<int>> Function() load = _assetChunks,
}) async {
  if (await isCurrent(file)) return;
  final pending = File('${file.path}.pending');
  try {
    await load().transform(gzip.decoder).pipe(pending.openWrite());
    if (!await isCurrent(pending)) {
      throw const FormatException('Invalid bundled dictionary');
    }
    await pending.rename(file.path);
  } finally {
    if (await pending.exists()) await pending.delete();
  }
}
