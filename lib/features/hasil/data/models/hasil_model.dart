// lib/features/hasil/data/models/hasil_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class HasilModel {
  final String id; // Firestore doc ID
  final String staffId;
  final String divisiId;
  final String periode;
  final double nilaiAkhir;
  final int peringkat;
  final bool terbaik;
  final StaffBrief? staff;
  final DivisiBrief? divisi;

  // Detail perhitungan MABAC
  final Map<String, double> matriks;
  final Map<String, double> normalisasi;
  final Map<String, double> terbobot;
  final Map<String, double> baa;
  final Map<String, double> jarakBaa;
  final Map<String, KriteriaBrief> kriteriaDetail;

  const HasilModel({
    required this.id,
    required this.staffId,
    required this.divisiId,
    required this.periode,
    required this.nilaiAkhir,
    required this.peringkat,
    required this.terbaik,
    this.staff,
    this.divisi,
    this.matriks = const {},
    this.normalisasi = const {},
    this.terbobot = const {},
    this.baa = const {},
    this.jarakBaa = const {},
    this.kriteriaDetail = const {},
  });

  factory HasilModel.fromFirestore(
    DocumentSnapshot doc, {
    StaffBrief? staff,
    DivisiBrief? divisi,
  }) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return HasilModel(
      id: doc.id,
      staffId: data['staff_id']?.toString() ?? '',
      divisiId: data['divisi_id']?.toString() ?? '',
      periode: data['periode']?.toString() ?? '',
      nilaiAkhir: (data['nilai_akhir'] as num?)?.toDouble() ?? 0.0,
      peringkat: (data['peringkat'] as num?)?.toInt() ?? 0,
      terbaik: data['terbaik'] as bool? ?? false,
      staff: staff,
      divisi: divisi,
      matriks: _numMap(data['matriks']),
      normalisasi: _numMap(data['normalisasi']),
      terbobot: _numMap(data['terbobot']),
      baa: _numMap(data['baa']),
      jarakBaa: _numMap(data['jarak_baa']),
      kriteriaDetail: _kriteriaMap(data['kriteria_detail']),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'staff_id': staffId,
        'divisi_id': divisiId,
        'periode': periode,
        'nilai_akhir': nilaiAkhir,
        'peringkat': peringkat,
        'terbaik': terbaik,
        'matriks': matriks,
        'normalisasi': normalisasi,
        'terbobot': terbobot,
        'baa': baa,
        'jarak_baa': jarakBaa,
        'kriteria_detail': kriteriaDetail.map((key, value) => MapEntry(key, value.toMap())),
      };

  bool get hasDetail => matriks.isNotEmpty || normalisasi.isNotEmpty || terbobot.isNotEmpty;
  bool get isPositive => nilaiAkhir >= 0;
  String get nilaiFormatted => '${isPositive ? '+' : ''}${nilaiAkhir.toStringAsFixed(4)}';

  Color get nilaiColor {
    if (nilaiAkhir > 0.1) return const Color(0xFF10B981);
    if (nilaiAkhir >= 0) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }
}

Map<String, double> _numMap(dynamic raw) {
  if (raw is! Map) return {};
  return raw.map((key, value) {
    final numValue = value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '') ?? 0.0;
    return MapEntry(key.toString(), numValue);
  });
}

Map<String, KriteriaBrief> _kriteriaMap(dynamic raw) {
  if (raw is! Map) return {};
  return raw.map((key, value) {
    final data = value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
    return MapEntry(
      key.toString(),
      KriteriaBrief(
        id: key.toString(),
        kode: data['kode']?.toString() ?? key.toString(),
        nama: data['nama']?.toString() ?? '-',
        tipe: data['tipe']?.toString() ?? 'benefit',
        bobot: data['bobot'] is num ? (data['bobot'] as num).toDouble() : 0.0,
      ),
    );
  });
}

class StaffBrief {
  final String id;
  final String nama;
  final String nim;
  final String jabatan;
  final DivisiBrief? divisi;

  const StaffBrief({
    required this.id,
    required this.nama,
    required this.nim,
    required this.jabatan,
    this.divisi,
  });
}

class DivisiBrief {
  final String id;
  final String nama;
  final String kode;

  const DivisiBrief({required this.id, required this.nama, required this.kode});
}

class KriteriaBrief {
  final String id;
  final String kode;
  final String nama;
  final String tipe;
  final double bobot;

  const KriteriaBrief({
    required this.id,
    required this.kode,
    required this.nama,
    required this.tipe,
    required this.bobot,
  });

  Map<String, dynamic> toMap() => {
        'kode': kode,
        'nama': nama,
        'tipe': tipe,
        'bobot': bobot,
      };
}
