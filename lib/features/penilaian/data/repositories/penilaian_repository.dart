// lib/features/penilaian/data/repositories/penilaian_repository.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_service.dart';

class PenilaianEntry {
  final String kriteriaId;
  final String labelNilai;
  final int nilai;

  const PenilaianEntry({
    required this.kriteriaId,
    required this.labelNilai,
    required this.nilai,
  });

  Map<String, dynamic> toMap() => {
        'kriteria_id': kriteriaId,
        'label_nilai': labelNilai,
        'nilai': nilai,
      };
}

class PenilaianRepository {
  Future<List<Map<String, dynamic>>> getAll({
    String? periode,
    String? staffId,
  }) async {
    Query query = FirebaseService.penilaian;
    if (periode != null && periode.isNotEmpty) {
      query = query.where('periode', isEqualTo: periode);
    }
    if (staffId != null && staffId.isNotEmpty) {
      query = query.where('staff_id', isEqualTo: staffId);
    }
    final snap = await query.get();
    return snap.docs.map((d) {
      final data = d.data() as Map<String, dynamic>;
      return {'id': d.id, ...data};
    }).toList();
  }

  Future<Map<String, bool>> getStatusByPeriode(String periode) async {
    if (periode.trim().isEmpty) return {};
    final snap = await FirebaseService.penilaian
        .where('periode', isEqualTo: periode.trim())
        .get();

    return {
      for (final d in snap.docs)
        ((d.data() as Map<String, dynamic>)['staff_id']?.toString() ?? ''): true
    }..remove('');
  }

  Future<void> store({
    required String staffId,
    required String periode,
    required List<PenilaianEntry> entries,
  }) async {
    final periodeValue = periode.trim();

    final existing = await FirebaseService.penilaian
        .where('staff_id', isEqualTo: staffId)
        .where('periode', isEqualTo: periodeValue)
        .get();

    if (existing.docs.isNotEmpty) {
      await FirebaseService.penilaian.doc(existing.docs.first.id).update({
        'penilaian': entries.map((e) => e.toMap()).toList(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    } else {
      await FirebaseService.penilaian.add({
        'staff_id': staffId,
        'periode': periodeValue,
        'penilaian': entries.map((e) => e.toMap()).toList(),
        'created_at': FieldValue.serverTimestamp(),
      });
    }

    // Supaya periode langsung muncul di filter sebelum proses Hitung MABAC.
    await FirebaseService.periode.doc(periodeValue).set({
      'nama': periodeValue,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> update({
    required String staffId,
    required String periode,
    required List<PenilaianEntry> entries,
  }) async {
    await store(staffId: staffId, periode: periode, entries: entries);
  }
}

final penilaianRepositoryProvider = Provider<PenilaianRepository>((ref) => PenilaianRepository());

final penilaianStatusProvider = FutureProvider.family<Map<String, bool>, String>((ref, periode) async {
  return ref.read(penilaianRepositoryProvider).getStatusByPeriode(periode);
});
