// lib/features/dashboard/data/repositories/dashboard_repository.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_service.dart';

class DashboardData {
  final int totalDivisi;
  final int totalStaff;
  final int totalKriteria;
  final int totalPenilaian;
  final String periodeTerbaru;
  final List<Map<String, dynamic>> staffTerbaik;

  const DashboardData({
    required this.totalDivisi,
    required this.totalStaff,
    required this.totalKriteria,
    required this.totalPenilaian,
    required this.periodeTerbaru,
    required this.staffTerbaik,
  });
}

class DashboardRepository {
  Future<DashboardData> getDashboard() async {
    final results = await Future.wait([
      FirebaseService.divisi.count().get(),
      FirebaseService.staff.count().get(),
      FirebaseService.kriteria.count().get(),
      FirebaseService.penilaian.count().get(),
      FirebaseService.periode.orderBy('nama', descending: true).limit(1).get(),
    ]);

    final totalDivisi = (results[0] as AggregateQuerySnapshot).count ?? 0;
    final totalStaff = (results[1] as AggregateQuerySnapshot).count ?? 0;
    final totalKriteria = (results[2] as AggregateQuerySnapshot).count ?? 0;
    final totalPenilaian = (results[3] as AggregateQuerySnapshot).count ?? 0;

    final periodeSnap = results[4] as QuerySnapshot;
    final periodeTerbaru = periodeSnap.docs.isNotEmpty
        ? _asMap(periodeSnap.docs.first.data())['nama']?.toString() ?? '-'
        : '-';

    final staffTerbaik = await _getStaffTerbaik(periodeTerbaru);

    return DashboardData(
      totalDivisi: totalDivisi,
      totalStaff: totalStaff,
      totalKriteria: totalKriteria,
      totalPenilaian: totalPenilaian,
      periodeTerbaru: periodeTerbaru,
      staffTerbaik: staffTerbaik,
    );
  }

  Future<List<Map<String, dynamic>>> _getStaffTerbaik(String periode) async {
    if (periode == '-' || periode.trim().isEmpty) {
      return [];
    }

    final hasilSnap =
        await FirebaseService.hasil.where('periode', isEqualTo: periode).get();

    final staffSnap = await FirebaseService.staff.get();
    final divisiSnap = await FirebaseService.divisi.get();

    final staffMap = {
      for (final doc in staffSnap.docs) doc.id: _asMap(doc.data()),
    };

    final divisiMap = {
      for (final doc in divisiSnap.docs) doc.id: _asMap(doc.data()),
    };

    final hasilRows = hasilSnap.docs.map((doc) {
      final data = _asMap(doc.data());

      final staffId = data['staff_id']?.toString() ?? '';
      final divisiId = data['divisi_id']?.toString() ?? '';

      final nestedStaff = _asMap(data['staff']);
      final nestedDivisi = _asMap(data['divisi']);

      final staffData = staffMap[staffId] ?? nestedStaff;
      final divisiData = divisiMap[divisiId] ?? nestedDivisi;

      return {
        'id': doc.id,
        'staff_id': staffId,
        'divisi_id': divisiId,
        'staff': {
          'nama': staffData['nama']?.toString() ?? '-',
          'nim': staffData['nim']?.toString() ?? '-',
          'jabatan': staffData['jabatan']?.toString() ?? '-',
        },
        'divisi': {
          'nama': divisiData['nama']?.toString() ?? '-',
          'kode': divisiData['kode']?.toString() ?? '??',
        },
        'nilai_akhir': _parseDouble(data['nilai_akhir']),
        'peringkat': _parseInt(data['peringkat']),
        'terbaik': _parseBool(data['terbaik']),
        'periode': data['periode']?.toString() ?? periode,
      };
    }).toList();

    var terbaikRows = hasilRows.where((row) {
      return row['terbaik'] == true;
    }).toList();

    // Fallback: kalau field terbaik belum tersimpan, ambil peringkat 1 tiap divisi.
    if (terbaikRows.isEmpty) {
      terbaikRows = hasilRows.where((row) {
        return row['peringkat'] == 1;
      }).toList();
    }

    terbaikRows.sort((a, b) {
      final nilaiA = _parseDouble(a['nilai_akhir']);
      final nilaiB = _parseDouble(b['nilai_akhir']);
      return nilaiB.compareTo(nilaiA);
    });

    return terbaikRows.take(6).toList();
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

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value.toString()) ?? 0;
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is num) return value.toDouble();

    return double.tryParse(value.toString()) ?? 0.0;
  }

  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is num) return value == 1;

    final text = value.toString().toLowerCase().trim();
    return text == 'true' || text == '1' || text == 'ya' || text == 'yes';
  }
}

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => DashboardRepository(),
);

final dashboardProvider = FutureProvider<DashboardData>((ref) async {
  return ref.read(dashboardRepositoryProvider).getDashboard();
});
