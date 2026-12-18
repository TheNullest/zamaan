import 'scheduling/schedule_draft.dart';

/// Folds common English, Persian and Arabic spelling variants for local search.
/// The projection never rewrites names, descriptions or persisted identities.
String workSearchKey(String value) =>
    normalizeScheduleDigits(value)
        .toLowerCase()
        .replaceAll('\u064a', '\u06cc')
        .replaceAll('\u0649', '\u06cc')
        .replaceAll('\u0643', '\u06a9')
        .replaceAll(RegExp(r'[\s\u200c\u200d]+'), ' ')
        .trim();

/// Matches every normalized query word across the supplied visible fields.
bool matchesWorkSearch(List<String> terms, Iterable<String?> fields) {
  if (terms.isEmpty) return true;
  final text = workSearchKey(fields.nonNulls.join(' '));
  return terms.every(text.contains);
}

/// Splits a local search query into the words required by [matchesWorkSearch].
List<String> workSearchTerms(String query) {
  final key = workSearchKey(query);
  return key.isEmpty ? const [] : key.split(' ');
}
