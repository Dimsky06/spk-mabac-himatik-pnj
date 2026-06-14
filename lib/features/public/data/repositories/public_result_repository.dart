// lib/features/public/data/repositories/public_result_repository.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_service.dart';

class PublicResultData {
  final String periode;
  final int totalDivisi;
  final int totalStaffDinilai;
  final int totalKriteria;
  final int totalPeriodeData;
  final PublicRankingRow? overallBest;
  final List<PublicDivisiRanking> divisiRankings;
  final List<PublicKriteriaItem> kriteria;

  const PublicResultData({
    required this.periode,
    required this.totalDivisi,
    required this.totalStaffDinilai,
    required this.totalKriteria,
    required this.totalPeriodeData,
    required this.overallBest,
    required this.divisiRankings,
    required this.kriteria,
  });
}

class PublicDivisiRanking {
  final String divisiId;
  final String nama;
  final String kode;
  final List<PublicRankingRow> rows;

  const PublicDivisiRanking({
    required this.divisiId,
    required this.nama,
    required this.kode,
    required this.rows,
  });

  PublicRankingRow? get best => rows.isEmpty ? null : rows.first;

  int get totalStaff => rows.length;
}

class PublicRankingRow {
  final String staffId;
  final String divisiId;
  final String nama;
  final String nim;
  final String jabatan;
  final String divisi;
  final String kodeDivisi;
  final int peringkat;
  final double nilai;

  const PublicRankingRow({
    required this.staffId,
    required this.divisiId,
    required this.nama,
    required this.nim,
    required this.jabatan,
    required this.divisi,
    required this.kodeDivisi,
    required this.peringkat,
    required this.nilai,
  });

  String get initial {
    final clean = nama.trim();

    if (clean.isEmpty || clean == '-') {
      return '?';
    }

    return clean[0].toUpperCase();
  }
}

class PublicKriteriaItem {
  final String kode;
  final String nama;

  const PublicKriteriaItem({
    required this.kode,
    required this.nama,
  });
}

class PublicResultRepository {
  Future<PublicResultData> getPublicResult() async {
    final periode = await _getLatestPeriode();

    final hasilSnap =
        await FirebaseService.hasil.where('periode', isEqualTo: periode).get();

    final staffSnap = await FirebaseService.staff.get();
    final divisiSnap = await FirebaseService.divisi.get();
    final kriteriaSnap = await FirebaseService.kriteria.get();
    final periodeSnap = await FirebaseService.periode.get();

    final staffMap = {
      for (final doc in staffSnap.docs) doc.id: _asMap(doc.data()),
    };

    final divisiMap = {
      for (final doc in divisiSnap.docs) doc.id: _asMap(doc.data()),
    };

    final rows = hasilSnap.docs.map((doc) {
      final data = _asMap(doc.data());

      final staffId = _cleanText(
        data['staff_id'] ?? data['staffId'] ?? data['id_staff'],
      );

      final divisiId = _cleanText(
        data['divisi_id'] ?? data['divisiId'] ?? data['id_divisi'],
      );

      final nestedStaff = _asMap(data['staff']);
      final nestedDivisi = _asMap(data['divisi']);

      final staffData = staffMap[staffId] ?? nestedStaff;
      final divisiData = divisiMap[divisiId] ?? nestedDivisi;

      return PublicRankingRow(
        staffId: staffId,
        divisiId: divisiId,
        nama: _cleanText(
          staffData['nama'] ?? data['nama_staff'] ?? data['nama'],
          fallback: '-',
        ),
        nim: _cleanText(
          staffData['nim'] ?? data['nim'],
          fallback: '-',
        ),
        jabatan: _cleanText(
          staffData['jabatan'] ?? data['jabatan'],
          fallback: '-',
        ),
        divisi: _cleanText(
          divisiData['nama'] ?? data['divisi_nama'] ?? data['nama_divisi'],
          fallback: '-',
        ),
        kodeDivisi: _cleanText(
          divisiData['kode'] ?? data['kode_divisi'],
          fallback: '??',
        ),
        peringkat: _parseInt(
          data['peringkat'] ?? data['rank'] ?? data['ranking'],
        ),
        nilai: _parseDouble(
          data['nilai_akhir'] ?? data['nilaiAkhir'] ?? data['si'],
        ),
      );
    }).where((row) {
      return row.nama != '-' || row.divisi != '-' || row.nilai != 0.0;
    }).toList();

    final overallBest = rows.isEmpty
        ? null
        : ([...rows]..sort((a, b) => b.nilai.compareTo(a.nilai))).first;

    final grouped = <String, List<PublicRankingRow>>{};

    for (final row in rows) {
      final key = row.divisiId.isNotEmpty ? row.divisiId : row.kodeDivisi;
      grouped.putIfAbsent(key, () => []).add(row);
    }

    final divisiRankings = grouped.entries.map((entry) {
      final sortedRows = [...entry.value]..sort(_sortRankingRows);
      final first = sortedRows.first;

      return PublicDivisiRanking(
        divisiId: first.divisiId,
        nama: first.divisi,
        kode: first.kodeDivisi,
        rows: sortedRows,
      );
    }).toList()
      ..sort((a, b) => a.nama.compareTo(b.nama));

    final kriteria = kriteriaSnap.docs.map((doc) {
      final data = _asMap(doc.data());

      return PublicKriteriaItem(
        kode: _cleanText(
          data['kode'] ?? data['kode_kriteria'],
          fallback: doc.id,
        ),
        nama: _cleanText(
          data['nama'] ?? data['nama_kriteria'] ?? data['kriteria'],
          fallback: '-',
        ),
      );
    }).toList()
      ..sort((a, b) => _kriteriaSortValue(a.kode).compareTo(
            _kriteriaSortValue(b.kode),
          ));

    return PublicResultData(
      periode: periode,
      totalDivisi: divisiSnap.docs.length,
      totalStaffDinilai: rows.length,
      totalKriteria:
          kriteria.isNotEmpty ? kriteria.length : kriteriaSnap.docs.length,
      totalPeriodeData: periodeSnap.docs.length,
      overallBest: overallBest,
      divisiRankings: divisiRankings,
      kriteria: kriteria,
    );
  }

  Future<String> _getLatestPeriode() async {
    final periodeSnap = await FirebaseService.periode
        .orderBy('nama', descending: true)
        .limit(1)
        .get();

    if (periodeSnap.docs.isNotEmpty) {
      final data = _asMap(periodeSnap.docs.first.data());

      return _cleanText(
        data['nama'],
        fallback: periodeSnap.docs.first.id,
      );
    }

    final hasilSnap = await FirebaseService.hasil.limit(1).get();

    if (hasilSnap.docs.isNotEmpty) {
      final data = _asMap(hasilSnap.docs.first.data());

      return _cleanText(
        data['periode'],
        fallback: '-',
      );
    }

    return '-';
  }

  static int _sortRankingRows(PublicRankingRow a, PublicRankingRow b) {
    final rankA = a.peringkat <= 0 ? 999999 : a.peringkat;
    final rankB = b.peringkat <= 0 ? 999999 : b.peringkat;

    final rankCompare = rankA.compareTo(rankB);

    if (rankCompare != 0) {
      return rankCompare;
    }

    return b.nilai.compareTo(a.nilai);
  }

  static int _kriteriaSortValue(String kode) {
    final number = RegExp(r'\d+').firstMatch(kode)?.group(0);

    if (number == null) {
      return 999;
    }

    return int.tryParse(number) ?? 999;
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return value.map(
        (key, val) => MapEntry(key.toString(), val),
      );
    }

    return <String, dynamic>{};
  }

  static String _cleanText(dynamic value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return fallback;
    }

    return text;
  }

  static int _parseInt(dynamic value) {
    if (value == null) {
      return 0;
    }

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value.toString()) ?? 0;
  }

  static double _parseDouble(dynamic value) {
    if (value == null) {
      return 0.0;
    }

    if (value is double) {
      return value;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString()) ?? 0.0;
  }
}

final publicResultRepositoryProvider = Provider<PublicResultRepository>(
  (ref) => PublicResultRepository(),
);

final publicResultProvider = FutureProvider<PublicResultData>((ref) async {
  return ref.read(publicResultRepositoryProvider).getPublicResult();
});
