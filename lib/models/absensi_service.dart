import 'package:flutter/foundation.dart';
import 'pegawai_data.dart';
import '../services/api_service.dart';
import '../services/audit_log_service.dart';
import '../utils/period_helper.dart';

const List<String> _absensiBulanList = [
  '',
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

int _asInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value == null) return 0;
  return int.tryParse(value.toString()) ?? 0;
}

/// Rekap absensi satu periode bulan (bersumber dari `attendance` / SET Absensi web,
/// atau agregasi fallback dari presensi harian `absensi_harian`).
class AbsensiRekapBulanan {
  final String label;
  final int year;
  final int month;
  final String? tglRekapAbsen;
  final int hariKerja;
  final int hadir;
  final int telat;
  final int izin;
  final int bucket0730_0800;
  final int bucket0801_0830;
  final int bucket0831_0900;
  final int bucketAfter0900;
  final int pulangSebelum1600;
  final int noInOut;
  final int apelHariBesar;
  final bool fromWebRekap;

  const AbsensiRekapBulanan({
    required this.label,
    required this.year,
    required this.month,
    this.tglRekapAbsen,
    this.hariKerja = 0,
    this.hadir = 0,
    this.telat = 0,
    this.izin = 0,
    this.bucket0730_0800 = 0,
    this.bucket0801_0830 = 0,
    this.bucket0831_0900 = 0,
    this.bucketAfter0900 = 0,
    this.pulangSebelum1600 = 0,
    this.noInOut = 0,
    this.apelHariBesar = 0,
    this.fromWebRekap = false,
  });

  /// Total catatan keterlambatan/ketidakdisiplinan periode ini.
  int get totalTelat {
    if (fromWebRekap) {
      final sumBuckets = bucket0730_0800 +
          bucket0801_0830 +
          bucket0831_0900 +
          bucketAfter0900 +
          pulangSebelum1600 +
          noInOut;
      return telat > 0 ? telat : sumBuckets;
    }
    return bucket0801_0830 + bucket0831_0900 + bucketAfter0900;
  }

  factory AbsensiRekapBulanan.empty(String label, int year, int month) {
    return AbsensiRekapBulanan(
      label: label,
      year: year,
      month: month,
    );
  }

  factory AbsensiRekapBulanan.fromApiMap(Map<String, dynamic> map) {
    final rawLabel = (map['bulan_label'] ?? '').toString().trim();
    final rawYear = _asInt(map['tahun']);
    final rawMonth = _asInt(map['bulan']);
    final parsedPeriod = parsePeriodYearMonth(
      rawLabel,
      fallbackYear: rawYear > 0 ? rawYear : DateTime.now().year,
      fallbackMonth: rawMonth > 0 ? rawMonth : DateTime.now().month,
    );
    final year = rawYear > 0 ? rawYear : parsedPeriod.year;
    final month = rawMonth > 0 ? rawMonth : parsedPeriod.month;
    final bulanNama = (month >= 1 && month <= 12)
        ? _absensiBulanList[month]
        : 'Bulan $month';
    final label = rawLabel.isNotEmpty ? rawLabel : '$bulanNama $year';

    return AbsensiRekapBulanan(
      label: label,
      year: year,
      month: month,
      tglRekapAbsen: map['tgl_rekap_absen']?.toString(),
      hariKerja: _asInt(map['hari_kerja']),
      hadir: _asInt(map['hadir']),
      telat: _asInt(map['telat']),
      izin: _asInt(map['izin']),
      bucket0730_0800: _asInt(map['telat_a']),
      bucket0801_0830: _asInt(map['telat_b']),
      bucket0831_0900: _asInt(map['telat_c']),
      bucketAfter0900: _asInt(map['telat_d']),
      pulangSebelum1600: _asInt(map['pulang_cepat']),
      noInOut: _asInt(map['no_in_out']),
      apelHariBesar: _asInt(map['apel_hari_besar']),
      fromWebRekap: true,
    );
  }
}

/// Gabungan ringkasan terbaru + daftar rincian rekap bulanan absensi.
class AbsensiOverview {
  final AttendanceSummary summary;
  final List<AbsensiRekapBulanan> rekapBulanan;

  const AbsensiOverview({
    required this.summary,
    required this.rekapBulanan,
  });
}

/// =============================================================
/// B7 — ABSENSI ASLI (check-in / check-out harian)
///
/// Menyimpan presensi ke tabel `absensi_harian` via Laravel API backend.
/// Ringkasan bulanan (Hadir/Telat/Izin) dihitung langsung dari tabel ini.
/// =============================================================
class AbsensiHarian {
  final int id;
  final String pegawaiId;
  final DateTime tanggal; // tanggal kerja (lokal)
  final DateTime? jamMasuk;
  final DateTime? jamPulang;
  final String status; // 'hadir' | 'telat' | 'izin'
  final String? keterangan;
  final String? fotoUrl;
  final double? lat;
  final double? lng;

  const AbsensiHarian({
    required this.id,
    required this.pegawaiId,
    required this.tanggal,
    required this.status,
    this.jamMasuk,
    this.jamPulang,
    this.keterangan,
    this.fotoUrl,
    this.lat,
    this.lng,
  });

  bool get sudahPulang => jamPulang != null;

  factory AbsensiHarian.fromRow(Map<String, dynamic> row) {
    DateTime? parse(dynamic v) =>
        v == null ? null : DateTime.tryParse(v.toString());
    return AbsensiHarian(
      id: (row['id'] as num).toInt(),
      pegawaiId: (row['pegawai_id'] ?? '') as String,
      tanggal: parse(row['tanggal']) ?? DateTime.now(),
      jamMasuk: parse(row['jam_masuk'])?.toUtc(),
      jamPulang: parse(row['jam_pulang'])?.toUtc(),
      status: (row['status'] ?? 'hadir') as String,
      keterangan: row['keterangan'] as String?,
      fotoUrl: row['foto_url'] as String?,
      lat: (row['lat'] as num?)?.toDouble(),
      lng: (row['lng'] as num?)?.toDouble(),
    );
  }
}

class AbsensiService {
  AbsensiService._();

  /// Batas jam masuk normal (07:00–08:00). Lebih dari ini dianggap telat.
  static const int jamBatasMasuk = 8;

  static String _tanggalKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Ambil record absensi hari ini milik user login (null jika belum absen).
  static Future<AbsensiHarian?> hariIni() async {
    try {
      final res = await ApiService.getAbsensi();
      if (res['success'] == true && res['data'] is List) {
        final list = res['data'] as List;
        final wibNow = DateTime.now().toUtc().add(const Duration(hours: 7));
        final todayStr = _tanggalKey(wibNow);
        for (final item in list) {
          final map = Map<String, dynamic>.from(item as Map);
          final tgl = (map['tanggal'] ?? '').toString();
          if (tgl.startsWith(todayStr)) {
            return AbsensiHarian.fromRow(map);
          }
        }
      }
    } catch (e) {
      debugPrint('Error get hariIni absensi: $e');
    }
    return null;
  }

  /// Check-in.
  static Future<void> checkIn({
    String? fotoUrl,
    double? lat,
    double? lng,
    String? keterangan,
  }) async {
    final res = await ApiService.checkinAbsensi(
      latitude: lat,
      longitude: lng,
      fotoUrl: fotoUrl,
      keterangan: keterangan,
    );
    if (res['success'] != true) {
      throw StateError(res['message']?.toString() ?? 'Gagal melakukan check-in.');
    }
    AuditLogService.logAction(
      userNik: 'PEGAWAI',
      userName: 'Pegawai',
      role: 'PEGAWAI',
      action: 'CREATE',
      module: 'Absensi',
      description: 'Check-in absensi hari ini',
    );
  }

  /// Check-out (isi jam pulang) untuk record hari ini.
  static Future<void> checkOut({required int id}) async {
    final res = await ApiService.checkoutAbsensi(id: id);
    if (res['success'] != true) {
      throw StateError(res['message']?.toString() ?? 'Gagal melakukan check-out.');
    }
    AuditLogService.logAction(
      userNik: 'PEGAWAI',
      userName: 'Pegawai',
      role: 'PEGAWAI',
      action: 'UPDATE',
      module: 'Absensi',
      description: 'Check-out absensi hari ini (ID: $id)',
    );
  }

  /// Ajukan izin cepat untuk hari ini (status 'izin').
  static Future<void> ajukanIzinHariIni({required String keterangan}) async {
    final res = await ApiService.checkinAbsensi(
      keterangan: 'Izin: $keterangan',
    );
    if (res['success'] != true) {
      throw StateError(res['message']?.toString() ?? 'Gagal mengajukan izin.');
    }
  }

  /// Riwayat absensi terbaru milik user login.
  static Future<List<AbsensiHarian>> riwayat({int limit = 30}) async {
    try {
      final res = await ApiService.getAbsensi();
      if (res['success'] == true && res['data'] is List) {
        return (res['data'] as List)
            .take(limit)
            .map((r) => AbsensiHarian.fromRow(Map<String, dynamic>.from(r as Map)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// Format label bulan & tahun dalam bahasa Indonesia (mis. `"Desember 2026"`).
  static String currentBulanLabel([DateTime? ref]) {
    final d = ref ?? DateTime.now();
    final nama = (d.month >= 1 && d.month <= 12)
        ? _absensiBulanList[d.month]
        : 'Bulan ${d.month}';
    return '$nama ${d.year}';
  }

  /// Ambil ringkasan terbaru dan daftar rekap bulanan dari endpoint `/absensi`.
  static Future<AbsensiOverview> fetchOverview({
    String? fallbackBulanLabel,
  }) async {
    final fallbackLabel = fallbackBulanLabel ?? currentBulanLabel();
    try {
      final res = await ApiService.getAbsensi();
      if (res['success'] == true) {
        return parseOverviewResponse(res, fallbackBulanLabel: fallbackLabel);
      }
    } catch (e) {
      debugPrint('Error fetch absensi overview: $e');
    }

    return AbsensiOverview(
      summary: AttendanceSummary(
        bulanLabel: fallbackLabel,
        hadir: 0,
        telat: 0,
        izin: 0,
      ),
      rekapBulanan: _build3MonthBucketsFromDaily(const []),
    );
  }

  /// Urai payload JSON `/absensi` menjadi [AbsensiOverview] terpadu.
  static AbsensiOverview parseOverviewResponse(
    Map<String, dynamic> res, {
    required String fallbackBulanLabel,
  }) {
    final rekapList = <AbsensiRekapBulanan>[];
    if (res['rekap_bulanan'] is List) {
      for (final item in res['rekap_bulanan'] as List) {
        if (item is Map) {
          rekapList.add(
            AbsensiRekapBulanan.fromApiMap(Map<String, dynamic>.from(item)),
          );
        }
      }
      rekapList.sort((a, b) {
        final yCmp = b.year.compareTo(a.year);
        if (yCmp != 0) return yCmp;
        return b.month.compareTo(a.month);
      });
    }

    final rawDaily = <Map<String, dynamic>>[];
    if (res['data'] is List) {
      for (final item in res['data'] as List) {
        if (item is Map) {
          rawDaily.add(Map<String, dynamic>.from(item));
        }
      }
    }

    final AttendanceSummary summary;
    if (res['summary'] is Map) {
      final s = Map<String, dynamic>.from(res['summary'] as Map);
      final hadir = _asInt(s['hadir']);
      final telat = _asInt(s['telat']);
      final izin = _asInt(s['izin']);
      final hariKerja = _asInt(s['hari_kerja']);
      final hasData = s.containsKey('has_data')
          ? s['has_data'] == true
          : (hadir + telat + izin > 0 || rekapList.isNotEmpty);
      final rawLabel = s['bulan_label']?.toString().trim() ?? '';
      summary = AttendanceSummary(
        bulanLabel: rawLabel.isNotEmpty ? rawLabel : fallbackBulanLabel,
        hadir: hadir,
        telat: telat,
        izin: izin,
        hariKerja: hariKerja,
        hasData: hasData,
        sumber: s['sumber']?.toString() ??
            (rekapList.isNotEmpty ? 'attendance' : null),
      );
    } else if (rekapList.isNotEmpty) {
      final latest = rekapList.first;
      summary = AttendanceSummary(
        bulanLabel: latest.label,
        hadir: latest.hadir,
        telat: latest.telat,
        izin: latest.izin,
        hariKerja: latest.hariKerja,
        hasData: true,
        sumber: 'attendance',
      );
    } else if (rawDaily.isNotEmpty) {
      summary = _summaryFromDailyRows(rawDaily, fallbackBulanLabel);
    } else {
      summary = AttendanceSummary(
        bulanLabel: fallbackBulanLabel,
        hadir: 0,
        telat: 0,
        izin: 0,
      );
    }

    final rekapOutput = rekapList.isNotEmpty
        ? rekapList
        : _build3MonthBucketsFromDaily(rawDaily);

    return AbsensiOverview(
      summary: summary,
      rekapBulanan: rekapOutput,
    );
  }

  /// Ringkasan periode terbaru untuk dashboard & layar ringkasan.
  static Future<AttendanceSummary> ringkasanBulan({
    required int tahun,
    required int bulan,
    required String bulanLabel,
  }) async {
    final overview = await fetchOverview(fallbackBulanLabel: bulanLabel);
    return overview.summary;
  }

  static AttendanceSummary _summaryFromDailyRows(
    List<Map<String, dynamic>> rows,
    String fallbackBulanLabel,
  ) {
    final now = DateTime.now();
    int refYear = now.year;
    int refMonth = now.month;
    DateTime? newestDate;
    for (final row in rows) {
      final d = DateTime.tryParse((row['tanggal'] ?? '').toString());
      if (d != null && (newestDate == null || d.isAfter(newestDate))) {
        newestDate = d;
      }
    }
    if (newestDate != null) {
      refYear = newestDate.year;
      refMonth = newestDate.month;
    }

    int hadir = 0;
    int telat = 0;
    int izin = 0;
    for (final row in rows) {
      final d = DateTime.tryParse((row['tanggal'] ?? '').toString());
      if (d == null || d.year != refYear || d.month != refMonth) continue;
      final status = (row['status'] ?? '').toString().trim().toUpperCase();
      if (status == 'HADIR') {
        hadir++;
      } else if (status == 'TELAT') {
        telat++;
      } else if (status == 'IZIN' || status == 'SAKIT' || status == 'CUTI') {
        izin++;
      }
    }

    final label = (refMonth >= 1 && refMonth <= 12)
        ? '${_absensiBulanList[refMonth]} $refYear'
        : fallbackBulanLabel;
    return AttendanceSummary(
      bulanLabel: label,
      hadir: hadir,
      telat: telat,
      izin: izin,
      hasData: hadir + telat + izin > 0,
      sumber: 'absensi_harian',
    );
  }

  static List<AbsensiRekapBulanan> _build3MonthBucketsFromDaily(
    List<Map<String, dynamic>> rows, [
    DateTime? nowOverride,
  ]) {
    final now = nowOverride ?? DateTime.now();
    final periods = List.generate(3, (i) {
      final d = DateTime(now.year, now.month - i, 1);
      return (year: d.year, month: d.month);
    });

    final result = <String, AbsensiRekapBulanan>{
      for (final p in periods)
        '${p.year}-${p.month}': AbsensiRekapBulanan.empty(
          '${_absensiBulanList[p.month]} ${p.year}',
          p.year,
          p.month,
        ),
    };

    for (final row in rows) {
      final tanggalRaw = row['tanggal'];
      if (tanggalRaw == null) continue;
      final tanggal = DateTime.tryParse(tanggalRaw.toString());
      if (tanggal == null) continue;

      final key = '${tanggal.year}-${tanggal.month}';
      final current = result[key];
      if (current == null) continue;

      final jamMasuk = _parseJamAbsen(row['jam_masuk']);
      final jamPulang = _parseJamAbsen(row['jam_pulang']);

      var b0730 = current.bucket0730_0800;
      var b0801 = current.bucket0801_0830;
      var b0831 = current.bucket0831_0900;
      var bAfter = current.bucketAfter0900;
      var pulangAwal = current.pulangSebelum1600;

      if (jamMasuk != null) {
        final menit = jamMasuk.hour * 60 + jamMasuk.minute;
        if (menit <= 8 * 60) {
          b0730++;
        } else if (menit <= 8 * 60 + 30) {
          b0801++;
        } else if (menit <= 9 * 60) {
          b0831++;
        } else {
          bAfter++;
        }
      }

      if (jamPulang != null && (jamPulang.hour * 60 + jamPulang.minute) < 16 * 60) {
        pulangAwal++;
      }

      result[key] = AbsensiRekapBulanan(
        label: current.label,
        year: current.year,
        month: current.month,
        bucket0730_0800: b0730,
        bucket0801_0830: b0801,
        bucket0831_0900: b0831,
        bucketAfter0900: bAfter,
        pulangSebelum1600: pulangAwal,
      );
    }

    return periods.map((p) => result['${p.year}-${p.month}']!).toList();
  }

  static DateTime? _parseJamAbsen(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    final parsedFull = DateTime.tryParse(s);
    if (parsedFull != null && (s.contains(' ') || s.contains('T'))) {
      return parsedFull;
    }
    final timePart = s.contains(' ') ? s.split(' ').last : s;
    final parts = timePart.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return DateTime(2000, 1, 1, h, m);
  }
}
