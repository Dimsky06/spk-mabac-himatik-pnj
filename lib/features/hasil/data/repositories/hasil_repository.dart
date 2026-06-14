// lib/features/hasil/data/repositories/hasil_repository.dart

import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_service.dart';
import '../models/hasil_model.dart';

class HasilRepository {
  Future<List<HasilModel>> getHasil({String? periode, String? divisiId}) async {
    Query query = FirebaseService.hasil;
    if (periode != null && periode.isNotEmpty) {
      query = query.where('periode', isEqualTo: periode);
    }

    final snap = await query.get();

    final staffSnap = await FirebaseService.staff.get();
    final divisiSnap = await FirebaseService.divisi.get();

    final staffMap = {
      for (final d in staffSnap.docs) d.id: d.data() as Map<String, dynamic>
    };
    final divisiMap = {
      for (final d in divisiSnap.docs) d.id: d.data() as Map<String, dynamic>
    };

    final list = snap.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final sData = staffMap[data['staff_id']];
      final dData = divisiMap[data['divisi_id']];

      DivisiBrief? divisiBrief;
      if (dData != null) {
        divisiBrief = DivisiBrief(
          id: data['divisi_id']?.toString() ?? '',
          nama: dData['nama']?.toString() ?? '',
          kode: dData['kode']?.toString() ?? '',
        );
      }

      StaffBrief? staffBrief;
      if (sData != null) {
        final sDivisiData = divisiMap[sData['divisi_id']];
        staffBrief = StaffBrief(
          id: data['staff_id']?.toString() ?? '',
          nama: sData['nama']?.toString() ?? '',
          nim: sData['nim']?.toString() ?? '',
          jabatan: sData['jabatan']?.toString() ?? '',
          divisi: sDivisiData != null
              ? DivisiBrief(
                  id: sData['divisi_id']?.toString() ?? '',
                  nama: sDivisiData['nama']?.toString() ?? '',
                  kode: sDivisiData['kode']?.toString() ?? '',
                )
              : null,
        );
      }

      return HasilModel.fromFirestore(doc, staff: staffBrief, divisi: divisiBrief);
    }).where((h) {
      if (divisiId == null || divisiId.isEmpty) return true;
      return h.divisiId == divisiId;
    }).toList();

    list.sort((a, b) {
      final divCmp = (a.divisi?.nama ?? '').compareTo(b.divisi?.nama ?? '');
      if (divCmp != 0) return divCmp;
      return a.peringkat.compareTo(b.peringkat);
    });

    return list;
  }

  Future<List<String>> getPeriodeList() async {
    final periodeSet = <String>{};

    final periodeSnap = await FirebaseService.periode.get();
    for (final d in periodeSnap.docs) {
      final data = d.data() as Map<String, dynamic>? ?? {};
      final nama = data['nama']?.toString();
      if (nama != null && nama.trim().isNotEmpty) periodeSet.add(nama.trim());
    }

    final penilaianSnap = await FirebaseService.penilaian.get();
    for (final d in penilaianSnap.docs) {
      final data = d.data() as Map<String, dynamic>? ?? {};
      final p = data['periode']?.toString();
      if (p != null && p.trim().isNotEmpty) periodeSet.add(p.trim());
    }

    final hasilSnap = await FirebaseService.hasil.get();
    for (final d in hasilSnap.docs) {
      final data = d.data() as Map<String, dynamic>? ?? {};
      final p = data['periode']?.toString();
      if (p != null && p.trim().isNotEmpty) periodeSet.add(p.trim());
    }

    final list = periodeSet.toList()..sort((a, b) => b.compareTo(a));
    return list;
  }

  /// Hitung MABAC per divisi, simpan ranking + detail matriks ke Firestore.
  Future<void> hitungMabac(String periode) async {
    final kriteriaSnap = await FirebaseService.kriteria.get();
    final kriteriaList = kriteriaSnap.docs.map((d) {
      final data = d.data() as Map<String, dynamic>;
      return {
        'id': d.id,
        'kode': data['kode']?.toString() ?? d.id,
        'nama': data['nama']?.toString() ?? '-',
        'bobot': (data['bobot'] as num?)?.toDouble() ?? 0.0,
        'tipe': data['tipe']?.toString() ?? 'benefit',
      };
    }).toList()
      ..sort((a, b) => (a['kode'] as String).compareTo(b['kode'] as String));

    if (kriteriaList.isEmpty) {
      throw Exception('Kriteria belum tersedia. Isi kriteria terlebih dahulu.');
    }

    final penilaianSnap = await FirebaseService.penilaian
        .where('periode', isEqualTo: periode)
        .get();

    if (penilaianSnap.docs.isEmpty) {
      throw Exception('Belum ada penilaian untuk periode $periode.');
    }

    final staffSnap = await FirebaseService.staff.get();
    final staffDivisiMap = {
      for (final d in staffSnap.docs)
        d.id: ((d.data() as Map<String, dynamic>)['divisi_id']?.toString() ?? '')
    };

    final Map<String, Map<String, double>> matriks = {};
    for (final doc in penilaianSnap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final sid = data['staff_id']?.toString() ?? '';
      if (sid.isEmpty) continue;

      final entries = data['penilaian'] as List? ?? [];
      matriks[sid] = {};
      for (final e in entries) {
        if (e is! Map) continue;
        final kid = e['kriteria_id']?.toString() ?? '';
        final val = (e['nilai'] as num?)?.toDouble() ?? 0.0;
        if (kid.isNotEmpty) matriks[sid]![kid] = val;
      }
    }

    if (matriks.isEmpty) {
      throw Exception('Data penilaian tidak valid.');
    }

    final groupedByDivisi = <String, List<String>>{};
    for (final sid in matriks.keys) {
      final divisiId = staffDivisiMap[sid] ?? '';
      if (divisiId.isEmpty) continue;
      groupedByDivisi.putIfAbsent(divisiId, () => []).add(sid);
    }

    if (groupedByDivisi.isEmpty) {
      throw Exception('Staff pada data penilaian belum memiliki divisi.');
    }

    final oldHasil = await FirebaseService.hasil
        .where('periode', isEqualTo: periode)
        .get();
    final batch = FirebaseService.db.batch();
    for (final d in oldHasil.docs) {
      batch.delete(d.reference);
    }

    final kriteriaIds = kriteriaList.map((k) => k['id'] as String).toList();
    final kriteriaDetail = {
      for (final k in kriteriaList)
        k['id'] as String: {
          'kode': k['kode'],
          'nama': k['nama'],
          'tipe': k['tipe'],
          'bobot': k['bobot'],
        }
    };

    for (final entry in groupedByDivisi.entries) {
      final divisiId = entry.key;
      final staffIds = entry.value;

      final minVal = <String, double>{};
      final maxVal = <String, double>{};
      for (final kid in kriteriaIds) {
        final vals = staffIds.map((s) => matriks[s]?[kid] ?? 0.0).toList();
        minVal[kid] = vals.reduce(min);
        maxVal[kid] = vals.reduce(max);
      }

      final normalized = <String, Map<String, double>>{};
      final weighted = <String, Map<String, double>>{};

      for (final sid in staffIds) {
        normalized[sid] = {};
        weighted[sid] = {};

        for (final k in kriteriaList) {
          final kid = k['id'] as String;
          final tipe = k['tipe'] as String;
          final bobot = k['bobot'] as double;
          final v = matriks[sid]?[kid] ?? 0.0;
          final mn = minVal[kid] ?? 0.0;
          final mx = maxVal[kid] ?? 0.0;
          final range = mx - mn;

          double n;
          if (range == 0) {
            n = 1.0;
          } else if (tipe.toLowerCase() == 'cost') {
            n = (mx - v) / range;
          } else {
            n = (v - mn) / range;
          }

          normalized[sid]![kid] = n;
          weighted[sid]![kid] = bobot * (n + 1);
        }
      }

      final baa = <String, double>{};
      for (final kid in kriteriaIds) {
        double product = 1.0;
        for (final sid in staffIds) {
          product *= weighted[sid]?[kid] ?? 0.0;
        }
        baa[kid] = product <= 0 ? 0.0 : pow(product, 1.0 / staffIds.length).toDouble();
      }

      final nilaiAkhir = <String, double>{};
      final jarakBaa = <String, Map<String, double>>{};
      for (final sid in staffIds) {
        double total = 0.0;
        jarakBaa[sid] = {};
        for (final kid in kriteriaIds) {
          final q = (weighted[sid]?[kid] ?? 0.0) - (baa[kid] ?? 0.0);
          jarakBaa[sid]![kid] = q;
          total += q;
        }
        nilaiAkhir[sid] = total;
      }

      final sorted = staffIds.toList()
        ..sort((a, b) => (nilaiAkhir[b] ?? 0.0).compareTo(nilaiAkhir[a] ?? 0.0));

      for (int i = 0; i < sorted.length; i++) {
        final sid = sorted[i];
        final ref = FirebaseService.hasil.doc();
        batch.set(ref, {
          'staff_id': sid,
          'divisi_id': divisiId,
          'periode': periode,
          'nilai_akhir': nilaiAkhir[sid] ?? 0.0,
          'peringkat': i + 1,
          'terbaik': i == 0,
          'matriks': matriks[sid] ?? {},
          'normalisasi': normalized[sid] ?? {},
          'terbobot': weighted[sid] ?? {},
          'baa': baa,
          'jarak_baa': jarakBaa[sid] ?? {},
          'kriteria_detail': kriteriaDetail,
          'created_at': FieldValue.serverTimestamp(),
        });
      }
    }

    batch.set(
      FirebaseService.periode.doc(periode),
      {'nama': periode, 'updated_at': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );

    await batch.commit();
  }
}

final hasilRepositoryProvider = Provider<HasilRepository>((ref) => HasilRepository());

final periodeListProvider = FutureProvider<List<String>>((ref) async {
  return ref.read(hasilRepositoryProvider).getPeriodeList();
});

final selectedPeriodeProvider = StateProvider<String?>((ref) => null);
final selectedDivisiHasilProvider = StateProvider<String?>((ref) => null);

final hasilProvider = FutureProvider<List<HasilModel>>((ref) async {
  final periode = ref.watch(selectedPeriodeProvider);
  final divisiId = ref.watch(selectedDivisiHasilProvider);
  return ref.read(hasilRepositoryProvider).getHasil(
        periode: periode,
        divisiId: divisiId,
      );
});
