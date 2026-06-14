// lib/features/kriteria/data/models/kriteria_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class KriteriaModel {
  final String id; // Firestore doc ID
  final String kode;
  final String nama;
  final String tipe; // 'benefit' | 'cost'
  final double bobot;
  final String? deskripsi;

  const KriteriaModel({
    required this.id,
    required this.kode,
    required this.nama,
    required this.tipe,
    required this.bobot,
    this.deskripsi,
  });

  factory KriteriaModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return KriteriaModel(
      id:        doc.id,
      kode:      data['kode']?.toString() ?? '',
      nama:      data['nama']?.toString() ?? '',
      tipe:      data['tipe']?.toString() ?? 'benefit',
      bobot:     (data['bobot'] as num?)?.toDouble() ?? 0.0,
      deskripsi: data['deskripsi']?.toString(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'kode':      kode,
    'nama':      nama,
    'tipe':      tipe,
    'bobot':     bobot,
    'deskripsi': deskripsi,
  };

  String get bobotPercent    => '${(bobot * 100).toStringAsFixed(1)}%';
  String get bobotFormatted  => bobot.toStringAsFixed(4);
  bool   get isBenefit       => tipe == 'benefit';
}

