// lib/features/staff/data/repositories/staff_repository.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_service.dart';
import '../models/staff_model.dart';
import '../../../divisi/data/models/divisi_model.dart';

class StaffRepository {
  Future<List<StaffModel>> getAll({String? divisiId}) async {
    Query query = FirebaseService.staff.orderBy('nama');
    if (divisiId != null) {
      query = query.where('divisi_id', isEqualTo: divisiId);
    }
    final snap = await query.get();

    // Ambil semua divisi sekaligus untuk lookup
    final divisiSnap = await FirebaseService.divisi.get();
    final divisiMap = {
      for (final d in divisiSnap.docs) d.id: DivisiModel.fromFirestore(d)
    };

    return snap.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final divisi = divisiMap[data['divisi_id']?.toString()];
      return StaffModel.fromFirestore(doc, divisi: divisi);
    }).toList();
  }

  Future<StaffModel> create(Map<String, dynamic> data) async {
    final ref = await FirebaseService.staff.add(data);
    final doc = await ref.get();
    return StaffModel.fromFirestore(doc);
  }

  Future<StaffModel> update(String id, Map<String, dynamic> data) async {
    await FirebaseService.staff.doc(id).update(data);
    final doc = await FirebaseService.staff.doc(id).get();
    return StaffModel.fromFirestore(doc);
  }

  Future<void> delete(String id) async {
    await FirebaseService.staff.doc(id).delete();
  }
}

final staffRepositoryProvider = Provider<StaffRepository>(
  (ref) => StaffRepository(),
);

final staffListProvider = FutureProvider<List<StaffModel>>((ref) async {
  return ref.read(staffRepositoryProvider).getAll();
});

