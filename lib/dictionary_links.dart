// A dictionary entry ID is an unsigned 32-bit integer in the Rust API.
int? dictionaryId(String? value) {
  if (value == null || !RegExp(r'^[0-9]{1,10}$').hasMatch(value)) return null;
  final id = int.tryParse(value);
  return id != null && id > 0 && id <= 0xffffffff ? id : null;
}

int? fragmentEntryId(Uri uri) => uri.fragment.startsWith('w')
    ? dictionaryId(uri.fragment.substring(1))
    : null;
