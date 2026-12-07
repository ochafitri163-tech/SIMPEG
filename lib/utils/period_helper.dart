/// Utilitas penguraian dan pengurutan label periode (bulan & tahun) secara konsisten.
library;

const Map<String, int> _monthMap = {
  'januari': 1,
  'january': 1,
  'februari': 2,
  'february': 2,
  'maret': 3,
  'march': 3,
  'april': 4,
  'mei': 5,
  'may': 5,
  'juni': 6,
  'june': 6,
  'juli': 7,
  'july': 7,
  'agustus': 8,
  'august': 8,
  'september': 9,
  'oktober': 10,
  'october': 10,
  'november': 11,
  'desember': 12,
  'december': 12,
};

/// Mengurai tahun dan bulan (1-12) dari label periode seperti "NOVEMBER 2026"
/// atau "THR 2026". Mengembalikan (year: 0, month: 0) jika tidak ditemukan.
({int year, int month}) parsePeriodYearMonth(
  String text, {
  int fallbackYear = 0,
  int fallbackMonth = 0,
}) {
  var year = fallbackYear;
  var month = fallbackMonth;
  final trimmed = text.trim();
  if (trimmed.isEmpty) return (year: year, month: month);

  final lower = trimmed.toLowerCase();
  for (final entry in _monthMap.entries) {
    if (lower.contains(entry.key)) {
      month = entry.value;
      break;
    }
  }

  final yearMatch = RegExp(r'\b(20\d{2})\b').firstMatch(trimmed);
  if (yearMatch != null) {
    year = int.tryParse(yearMatch.group(1) ?? '') ?? year;
  }

  return (year: year, month: month);
}

/// Pembanding untuk mengurutkan periode dari yang paling baru ke paling lama.
int comparePeriodDesc(
  String aLabel,
  String bLabel, {
  int aId = 0,
  int bId = 0,
}) {
  final a = parsePeriodYearMonth(aLabel);
  final b = parsePeriodYearMonth(bLabel);
  final yearCmp = b.year.compareTo(a.year);
  if (yearCmp != 0) return yearCmp;
  final monthCmp = b.month.compareTo(a.month);
  if (monthCmp != 0) return monthCmp;
  return bId.compareTo(aId);
}

/// Mengurutkan daftar item dari periode terbaru ke terlama, dan secara opsional
/// menghapus duplikat periode yang sama (mempertahankan entri terbaru).
List<T> sortByPeriodDesc<T>(
  Iterable<T> items, {
  required String Function(T item) labelOf,
  int Function(T item)? idOf,
  bool dedupeByPeriod = false,
}) {
  final list = items.toList();
  list.sort((a, b) => comparePeriodDesc(
        labelOf(a),
        labelOf(b),
        aId: idOf?.call(a) ?? 0,
        bId: idOf?.call(b) ?? 0,
      ));

  if (!dedupeByPeriod) return list;

  final seen = <String>{};
  final result = <T>[];
  for (final item in list) {
    final label = labelOf(item);
    final parsed = parsePeriodYearMonth(label);
    final key = (parsed.year > 0 && parsed.month > 0)
        ? '${parsed.year}-${parsed.month}'
        : label.trim().toLowerCase();
    if (seen.add(key)) {
      result.add(item);
    }
  }
  return result;
}
