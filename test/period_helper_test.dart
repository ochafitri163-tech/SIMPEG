import 'package:flutter_test/flutter_test.dart';
import 'package:simpeg_mobile/utils/period_helper.dart';

void main() {
  test('parsePeriodYearMonth extracts year and month across casings', () {
    expect(
      parsePeriodYearMonth('NOVEMBER 2026'),
      equals((year: 2026, month: 11)),
    );
    expect(
      parsePeriodYearMonth('Juli 2026'),
      equals((year: 2026, month: 7)),
    );
    expect(
      parsePeriodYearMonth('THR 2025'),
      equals((year: 2025, month: 0)),
    );
  });

  test('sortByPeriodDesc orders newest period first and dedupes when requested',
      () {
    final items = [
      (id: 2, label: 'JULI 2026'),
      (id: 5, label: 'Oktober 2026'),
      (id: 9, label: 'NOVEMBER 2026'),
      (id: 3, label: 'November 2026'),
    ];

    final sorted = sortByPeriodDesc(
      items,
      labelOf: (e) => e.label,
      idOf: (e) => e.id,
      dedupeByPeriod: true,
    );

    expect(sorted.map((e) => e.label).toList(), [
      'NOVEMBER 2026',
      'Oktober 2026',
      'JULI 2026',
    ]);
    expect(sorted.first.id, 9);
  });
}
