// lib/features/kriteria/data/repositories/kriteria_repository.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/firebase/firebase_service.dart';
import '../models/kriteria_model.dart';

class KriteriaRepository {
  Future<List<KriteriaModel>> getAll() async {
    final snap = await FirebaseService.kriteria.orderBy('kode').get();
    return snap.docs.map(KriteriaModel.fromFirestore).toList();
  }

  Future<KriteriaModel> update(String id, Map<String, dynamic> data) async {
    await FirebaseService.kriteria.doc(id).update(data);
    final doc = await FirebaseService.kriteria.doc(id).get();
    return KriteriaModel.fromFirestore(doc);
  }
}

final kriteriaRepositoryProvider = Provider<KriteriaRepository>(
  (ref) => KriteriaRepository(),
);

final kriteriaListProvider = FutureProvider<List<KriteriaModel>>((ref) async {
  return ref.read(kriteriaRepositoryProvider).getAll();
});

