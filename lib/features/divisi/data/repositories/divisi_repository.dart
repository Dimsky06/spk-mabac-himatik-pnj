// lib/features/divisi/data/repositories/divisi_repository.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_service.dart';
import '../models/divisi_model.dart';

class DivisiRepository {
  Future<List<DivisiModel>> getAll() async {
    final snap = await FirebaseService.divisi.orderBy('nama').get();
    return snap.docs.map(DivisiModel.fromFirestore).toList();
  }

  Future<DivisiModel> create(Map<String, dynamic> data) async {
    final ref = await FirebaseService.divisi.add(data);
    final doc = await ref.get();
    return DivisiModel.fromFirestore(doc);
  }

  Future<DivisiModel> update(String id, Map<String, dynamic> data) async {
    await FirebaseService.divisi.doc(id).update(data);
    final doc = await FirebaseService.divisi.doc(id).get();
    return DivisiModel.fromFirestore(doc);
  }

  Future<void> delete(String id) async {
    await FirebaseService.divisi.doc(id).delete();
  }
}

final divisiRepositoryProvider = Provider<DivisiRepository>(
  (ref) => DivisiRepository(),
);

final divisiListProvider = FutureProvider<List<DivisiModel>>((ref) async {
  return ref.read(divisiRepositoryProvider).getAll();
});
