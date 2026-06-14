// lib/features/divisi/data/models/divisi_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class DivisiModel {
  final String id; // Firestore doc ID
  final String nama;
  final String kode;
  final String? deskripsi;
  final bool aktif;

  const DivisiModel({
    required this.id,
    required this.nama,
    required this.kode,
    this.deskripsi,
    required this.aktif,
  });

  static bool _parseAktif(dynamic value) {
    if (value == null) return true;

    if (value is bool) {
      return value;
    }

    if (value is num) {
      return value == 1;
    }

    if (value is String) {
      final v = value.toLowerCase().trim();
      return v == 'true' || v == '1' || v == 'aktif' || v == 'yes';
    }

    return true;
  }

  factory DivisiModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};

    return DivisiModel(
      id: doc.id,
      nama: data['nama']?.toString() ?? '',
      kode: data['kode']?.toString() ?? '',
      deskripsi: data['deskripsi']?.toString(),
      aktif: _parseAktif(data['aktif']),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'nama': nama,
        'kode': kode,
        'deskripsi': deskripsi,
        'aktif': aktif,
      };

  String get initial {
    final cleanKode = kode.trim();

    if (cleanKode.length >= 2) {
      return cleanKode.substring(0, 2).toUpperCase();
    }

    if (cleanKode.isNotEmpty) {
      return cleanKode.toUpperCase();
    }

    return '??';
  }
}
