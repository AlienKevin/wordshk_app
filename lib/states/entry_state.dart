import 'package:flutter/foundation.dart';
import '../src/rust/api/api.dart' show Script, getEntryId;

typedef EntryLookup = Future<int?> Function(
    {required String query, required Script script});

class EntryState extends ChangeNotifier {
  EntryState({EntryLookup lookup = getEntryId}) : _lookup = lookup;
  final EntryLookup _lookup;
  int? entryId;
  (String, Script, int?)? _cached;
  int _generation = 0;

  Future<void> setSelectedContent(String? content, Script script) async {
    final generation = ++_generation;
    // Invalidate the previous menu item immediately, including when a
    // long-press changes selection while a dictionary query is pending.
    _update(null);
    if (content == null || content.isEmpty) return;
    final cached = _cached;
    if (cached != null && cached.$1 == content && cached.$2 == script) {
      _update(cached.$3);
      return;
    }
    final id = await _lookup(query: content, script: script);
    if (generation != _generation) return;
    _cached = (content, script, id);
    _update(id);
  }

  void _update(int? value) {
    if (entryId == value) return;
    entryId = value;
    notifyListeners();
  }

  @override
  void dispose() {
    ++_generation;
    super.dispose();
  }
}
