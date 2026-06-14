// lib/features/hasil/screens/hasil_detail_matrix_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/firebase_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/stat_card.dart';

class HasilDetailMatrixScreen extends ConsumerWidget {
  final String periode;
  final String divisiId;
  final String divisiNama;

  const HasilDetailMatrixScreen({
    super.key,
    required this.periode,
    required this.divisiId,
    required this.divisiNama,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = MabacDetailArgs(
      periode: periode,
      divisiId: divisiId,
      divisiNama: divisiNama,
    );

    final detailAsync = ref.watch(mabacDetailProvider(args));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Matriks MABAC'),
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          title: 'Gagal memuat detail matriks',
          subtitle: parseFirebaseError(e),
          icon: Icons.error_outline,
          onRetry: () => ref.invalidate(mabacDetailProvider(args)),
        ),
        data: (data) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(mabacDetailProvider(args));
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                _HeaderCard(data: data),
                const SizedBox(height: 14),
                _WeightSection(data: data),
                const SizedBox(height: 14),
                _MatrixSection(
                  number: '1',
                  title: 'Matriks Keputusan (X)',
                  formula: 'xij = nilai penilaian staff i pada kriteria j',
                  description: 'Nilai asli hasil penilaian. Skala 1 sampai 5.',
                  data: data,
                  type: MatrixType.x,
                ),
                const SizedBox(height: 14),
                _MatrixSection(
                  number: '2',
                  title: 'Matriks Ternormalisasi (N)',
                  formula:
                      'Benefit: nij = (x − xmin) / (xmax − xmin)\nCost: nij = (xmax − x) / (xmax − xmin)',
                  description:
                      'Nilai dinormalisasi ke rentang 0 sampai 1. Jika xmax = xmin, nilai normalisasi dianggap 1.',
                  data: data,
                  type: MatrixType.n,
                ),
                const SizedBox(height: 14),
                _MatrixSection(
                  number: '3',
                  title: 'Matriks Berbobot (V)',
                  formula: 'vij = wj × nij + wj',
                  description:
                      'Elemen normalisasi dikalikan dan ditambah bobot kriteria.',
                  data: data,
                  type: MatrixType.v,
                ),
                const SizedBox(height: 14),
                _BaaSection(data: data),
                const SizedBox(height: 14),
                _MatrixSection(
                  number: '5',
                  title: 'Matriks Jarak dari Batas Area (Q)',
                  formula: 'qij = vij − gj',
                  description:
                      'Nilai positif berarti berada di atas batas BAA, sedangkan nilai negatif berada di bawah batas BAA.',
                  data: data,
                  type: MatrixType.q,
                  showSi: true,
                ),
                const SizedBox(height: 14),
                _FinalRankingSection(data: data),
              ],
            ),
          );
        },
      ),
    );
  }
}

class MabacDetailArgs {
  final String periode;
  final String divisiId;
  final String divisiNama;

  const MabacDetailArgs({
    required this.periode,
    required this.divisiId,
    required this.divisiNama,
  });

  @override
  bool operator ==(Object other) {
    return other is MabacDetailArgs &&
        other.periode == periode &&
        other.divisiId == divisiId &&
        other.divisiNama == divisiNama;
  }

  @override
  int get hashCode => Object.hash(periode, divisiId, divisiNama);
}

final mabacDetailProvider =
    FutureProvider.family<MabacDetailData, MabacDetailArgs>((ref, args) async {
  final periode = args.periode.trim();
  final divisiId = args.divisiId.trim();

  if (periode.isEmpty || divisiId.isEmpty) {
    throw Exception('Periode atau divisi tidak valid.');
  }

  final hasilSnap =
      await FirebaseService.hasil.where('periode', isEqualTo: periode).get();

  final hasilDocs = hasilSnap.docs.where((doc) {
    final data = _asMap(doc.data());
    return data['divisi_id']?.toString() == divisiId;
  }).toList();

  if (hasilDocs.isEmpty) {
    throw Exception('Detail matriks belum tersedia untuk divisi ini.');
  }

  final staffSnap = await FirebaseService.staff.get();
  final divisiDoc = await FirebaseService.divisi.doc(divisiId).get();
  final kriteriaSnap = await FirebaseService.kriteria.get();

  final staffMap = {
    for (final doc in staffSnap.docs) doc.id: _asMap(doc.data()),
  };

  final divisiData = _asMap(divisiDoc.data());
  final firstData = _asMap(hasilDocs.first.data());

  final criteriaDetailRaw = _asMap(firstData['kriteria_detail']);

  List<MabacCriteria> criteria = criteriaDetailRaw.entries.map((entry) {
    final detail = _asMap(entry.value);

    return MabacCriteria(
      id: entry.key,
      kode: detail['kode']?.toString() ?? entry.key,
      nama: detail['nama']?.toString() ?? '-',
      tipe: detail['tipe']?.toString() ?? 'benefit',
      bobot: _toDouble(detail['bobot']),
    );
  }).toList();

  // Fallback kalau hasil lama belum punya field kriteria_detail.
  if (criteria.isEmpty) {
    criteria = kriteriaSnap.docs.map((doc) {
      final data = _asMap(doc.data());

      return MabacCriteria(
        id: doc.id,
        kode: data['kode']?.toString() ?? doc.id,
        nama: data['nama']?.toString() ?? '-',
        tipe: data['tipe']?.toString() ?? 'benefit',
        bobot: _toDouble(data['bobot']),
      );
    }).toList();
  }

  criteria.sort(
    (a, b) => _criteriaSortValue(a.kode).compareTo(
      _criteriaSortValue(b.kode),
    ),
  );

  if (criteria.isEmpty) {
    throw Exception('Data kriteria belum tersedia.');
  }

  final baa = _doubleMap(firstData['baa']);

  final rows = hasilDocs.map((doc) {
    final data = _asMap(doc.data());
    final staffId = data['staff_id']?.toString() ?? '';
    final staffData = staffMap[staffId] ?? <String, dynamic>{};

    return MabacAlternativeRow(
      staffId: staffId,
      nama: staffData['nama']?.toString() ?? '-',
      nim: staffData['nim']?.toString() ?? '-',
      jabatan: staffData['jabatan']?.toString() ?? '-',
      peringkat: _toInt(data['peringkat']),
      nilaiAkhir: _toDouble(data['nilai_akhir']),
      matriks: _doubleMap(data['matriks']),
      normalisasi: _doubleMap(data['normalisasi']),
      terbobot: _doubleMap(data['terbobot']),
      jarakBaa: _doubleMap(data['jarak_baa']),
    );
  }).toList()
    ..sort((a, b) {
      final rankA = a.peringkat <= 0 ? 999999 : a.peringkat;
      final rankB = b.peringkat <= 0 ? 999999 : b.peringkat;

      final rankCompare = rankA.compareTo(rankB);
      if (rankCompare != 0) return rankCompare;

      return b.nilaiAkhir.compareTo(a.nilaiAkhir);
    });

  if (rows.isEmpty) {
    throw Exception('Data alternatif tidak tersedia.');
  }

  final minValue = <String, double>{};
  final maxValue = <String, double>{};

  for (final c in criteria) {
    final values = rows.map((r) => r.matriks[c.id] ?? 0.0).toList()..sort();

    minValue[c.id] = values.isEmpty ? 0.0 : values.first;
    maxValue[c.id] = values.isEmpty ? 0.0 : values.last;
  }

  return MabacDetailData(
    periode: periode,
    divisiId: divisiId,
    divisiNama: divisiData['nama']?.toString() ?? args.divisiNama,
    divisiKode: divisiData['kode']?.toString() ?? '',
    criteria: criteria,
    rows: rows,
    baa: baa,
    minValue: minValue,
    maxValue: maxValue,
  );
});

class MabacDetailData {
  final String periode;
  final String divisiId;
  final String divisiNama;
  final String divisiKode;
  final List<MabacCriteria> criteria;
  final List<MabacAlternativeRow> rows;
  final Map<String, double> baa;
  final Map<String, double> minValue;
  final Map<String, double> maxValue;

  const MabacDetailData({
    required this.periode,
    required this.divisiId,
    required this.divisiNama,
    required this.divisiKode,
    required this.criteria,
    required this.rows,
    required this.baa,
    required this.minValue,
    required this.maxValue,
  });
}

class MabacCriteria {
  final String id;
  final String kode;
  final String nama;
  final String tipe;
  final double bobot;

  const MabacCriteria({
    required this.id,
    required this.kode,
    required this.nama,
    required this.tipe,
    required this.bobot,
  });
}

class MabacAlternativeRow {
  final String staffId;
  final String nama;
  final String nim;
  final String jabatan;
  final int peringkat;
  final double nilaiAkhir;
  final Map<String, double> matriks;
  final Map<String, double> normalisasi;
  final Map<String, double> terbobot;
  final Map<String, double> jarakBaa;

  const MabacAlternativeRow({
    required this.staffId,
    required this.nama,
    required this.nim,
    required this.jabatan,
    required this.peringkat,
    required this.nilaiAkhir,
    required this.matriks,
    required this.normalisasi,
    required this.terbobot,
    required this.jarakBaa,
  });
}

enum MatrixType { x, n, v, q }

class _HeaderCard extends StatelessWidget {
  final MabacDetailData data;

  const _HeaderCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final kode = data.divisiKode.trim().isEmpty ? '-' : data.divisiKode;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📐 Detail Perhitungan MABAC',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Divisi: ${data.divisiNama} ($kode)',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Periode: ${data.periode} · ${data.rows.length} alternatif · ${data.criteria.length} kriteria',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightSection extends StatelessWidget {
  final MabacDetailData data;

  const _WeightSection({required this.data});

  @override
  Widget build(BuildContext context) {
    final total = data.criteria.fold<double>(0.0, (sum, c) => sum + c.bobot);

    return _SectionCard(
      number: 'W',
      title: 'Bobot Kriteria (W)',
      subtitle: 'Total bobot semua kriteria = ${total.toStringAsFixed(4)}',
      child: Column(
        children: data.criteria.map((c) {
          final tipeText =
              c.tipe.toLowerCase() == 'cost' ? 'Cost ↓' : 'Benefit ↑';

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Container(
                  width: 44,
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    c.kode,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${c.nama}\n$tipeText',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
                Text(
                  '${c.bobot.toStringAsFixed(4)}\n${(c.bobot * 100).toStringAsFixed(1)}%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MatrixSection extends StatelessWidget {
  final String number;
  final String title;
  final String formula;
  final String description;
  final MabacDetailData data;
  final MatrixType type;
  final bool showSi;

  const _MatrixSection({
    required this.number,
    required this.title,
    required this.formula,
    required this.description,
    required this.data,
    required this.type,
    this.showSi = false,
  });

  @override
  Widget build(BuildContext context) {
    final dataRows = <DataRow>[
      ...data.rows.map((row) {
        return DataRow(
          cells: [
            DataCell(
              SizedBox(
                width: 160,
                child: Text(
                  row.peringkat == 1 ? '⭐ ${row.nama}' : row.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: row.peringkat == 1
                        ? AppColors.gold
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            ...data.criteria.map((c) {
              final value = _matrixValue(row, c.id, type);
              final color = type == MatrixType.q
                  ? (value >= 0 ? AppColors.green : AppColors.red)
                  : AppColors.textPrimary;

              return DataCell(
                Text(
                  _formatMatrixValue(value, type),
                  style: TextStyle(
                    color: color,
                    fontWeight: type == MatrixType.q
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              );
            }),
            if (showSi)
              DataCell(
                Text(
                  _formatSigned(row.nilaiAkhir, digits: 6),
                  style: TextStyle(
                    color:
                        row.nilaiAkhir >= 0 ? AppColors.green : AppColors.red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        );
      }),
    ];

    if (type == MatrixType.x) {
      dataRows.addAll([
        DataRow(
          cells: [
            const DataCell(
              Text(
                'Nilai Tertinggi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            ...data.criteria.map(
              (c) => DataCell(
                Text(_formatNumber(data.maxValue[c.id] ?? 0.0, 0)),
              ),
            ),
          ],
        ),
        DataRow(
          cells: [
            const DataCell(
              Text(
                'Nilai Terendah',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            ...data.criteria.map(
              (c) => DataCell(
                Text(_formatNumber(data.minValue[c.id] ?? 0.0, 0)),
              ),
            ),
          ],
        ),
      ]);
    }

    return _SectionCard(
      number: number,
      title: title,
      subtitle: '$formula\n$description',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            AppColors.bg.withOpacity(0.6),
          ),
          dataRowMinHeight: 48,
          dataRowMaxHeight: 58,
          columns: [
            const DataColumn(label: Text('Staff')),
            ...data.criteria.map(
              (c) => DataColumn(
                label: Text(
                  c.kode,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (showSi) const DataColumn(label: Text('Si')),
          ],
          rows: dataRows,
        ),
      ),
    );
  }

  double _matrixValue(
    MabacAlternativeRow row,
    String criteriaId,
    MatrixType type,
  ) {
    switch (type) {
      case MatrixType.x:
        return row.matriks[criteriaId] ?? 0.0;
      case MatrixType.n:
        return row.normalisasi[criteriaId] ?? 0.0;
      case MatrixType.v:
        return row.terbobot[criteriaId] ?? 0.0;
      case MatrixType.q:
        return row.jarakBaa[criteriaId] ?? 0.0;
    }
  }
}

class _BaaSection extends StatelessWidget {
  final MabacDetailData data;

  const _BaaSection({required this.data});

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      number: '4',
      title: 'Batas Area Aproksimasi (G)',
      subtitle:
          'gj = (∏ vij)^(1/m)\nRata-rata geometri dari semua elemen berbobot per kriteria.',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            AppColors.bg.withOpacity(0.6),
          ),
          columns: [
            const DataColumn(label: Text('Elemen')),
            ...data.criteria.map(
              (c) => DataColumn(
                label: Text(
                  c.kode,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
          rows: [
            DataRow(
              cells: [
                const DataCell(
                  Text(
                    'gj (Batas Area)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                ...data.criteria.map(
                  (c) => DataCell(
                    Text(_formatNumber(data.baa[c.id] ?? 0.0, 4)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FinalRankingSection extends StatelessWidget {
  final MabacDetailData data;

  const _FinalRankingSection({required this.data});

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      number: '6',
      title: 'Nilai Akhir (Si) & Perankingan',
      subtitle:
          'Si = Σ qij\nStaff dengan nilai Si terbesar adalah staff terbaik divisi.',
      child: Column(
        children: data.rows.map((row) {
          final isBest = row.peringkat == 1;
          final rankLabel = row.peringkat == 1
              ? '🥇'
              : row.peringkat == 2
                  ? '🥈'
                  : row.peringkat == 3
                      ? '🥉'
                      : '#${row.peringkat}';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isBest
                  ? AppColors.gold.withOpacity(0.10)
                  : AppColors.bg.withOpacity(0.35),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isBest
                    ? AppColors.gold.withOpacity(0.45)
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Text(
                  rankLabel,
                  style: const TextStyle(fontSize: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isBest ? '${row.nama} ⭐ TERBAIK' : row.nama,
                        style: TextStyle(
                          color:
                              isBest ? AppColors.gold : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${row.nim} · ${row.jabatan}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  _formatSigned(row.nilaiAkhir, digits: 6),
                  style: TextStyle(
                    color:
                        row.nilaiAkhir >= 0 ? AppColors.green : AppColors.red,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionCard({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    number,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;

  if (value is Map) {
    return value.map((key, val) => MapEntry(key.toString(), val));
  }

  return <String, dynamic>{};
}

Map<String, double> _doubleMap(dynamic value) {
  final map = _asMap(value);

  return map.map((key, val) {
    return MapEntry(key, _toDouble(val));
  });
}

double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is num) return value.toDouble();

  return double.tryParse(value.toString()) ?? 0.0;
}

int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();

  return int.tryParse(value.toString()) ?? 0;
}

int _criteriaSortValue(String kode) {
  final number = RegExp(r'\d+').firstMatch(kode)?.group(0);

  if (number == null) return 999;

  return int.tryParse(number) ?? 999;
}

String _formatNumber(double value, int digits) {
  return value.toStringAsFixed(digits);
}

String _formatMatrixValue(double value, MatrixType type) {
  if (type == MatrixType.x) return value.toStringAsFixed(0);
  if (type == MatrixType.q) return _formatSigned(value, digits: 4);

  return value.toStringAsFixed(4);
}

String _formatSigned(double value, {int digits = 4}) {
  final formatted = value.toStringAsFixed(digits);

  return value >= 0 ? '+$formatted' : formatted;
}
