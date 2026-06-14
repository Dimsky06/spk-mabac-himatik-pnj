// lib/features/staff/data/models/staff_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../divisi/data/models/divisi_model.dart';

class StaffModel {
  final String id;
  final String divisiId;
  final String nama;
  final String nim;
  final String jabatan;
  final String? foto;
  final bool aktif;
  final DivisiModel? divisi;

  const StaffModel({
    required this.id,
    required this.divisiId,
    required this.nama,
    required this.nim,
    required this.jabatan,
    this.foto,
    required this.aktif,
    this.divisi,
  });

  static bool _parseAktif(dynamic value) {
    if (value == null) return true;
    if (value is bool) return value;
    if (value is num) return value == 1;
    if (value is String) {
      final v = value.toLowerCase().trim();
      return v == 'true' || v == '1' || v == 'aktif' || v == 'yes';
    }
    return true;
  }

  factory StaffModel.fromFirestore(DocumentSnapshot doc,
      {DivisiModel? divisi}) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};

    return StaffModel(
      id: doc.id,
      divisiId: data['divisi_id']?.toString() ?? '',
      nama: data['nama']?.toString() ?? '',
      nim: data['nim']?.toString() ?? '',
      jabatan: data['jabatan']?.toString() ?? 'Staff',
      foto: data['foto']?.toString(),
      aktif: _parseAktif(data['aktif']),
      divisi: divisi,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'divisi_id': divisiId,
        'nama': nama,
        'nim': nim,
        'jabatan': jabatan,
        'aktif': aktif,
      };
}
