// lib/features/chatbot/data/repositories/chatbot_repository.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/firebase/firebase_service.dart';

class ChatbotRepository {
  Future<String> chat({
    required String message,
    required List<Map<String, dynamic>> history,
    String? periode,
  }) async {
    final contextData = await _loadRankingContext(periode: periode);
    final cleanMessage = message.trim();

    // Mode aman untuk UAS:
    // Jawaban HIMATIK-AI diambil langsung dari data Firestore agar stabil,
    // tidak kosong, dan tidak bergantung pada respons API eksternal.
    return _localAnswer(cleanMessage, contextData);
  }

  Future<_RankingContext> _loadRankingContext({String? periode}) async {
    String? activePeriode = periode;

    if (activePeriode == null || activePeriode.trim().isEmpty) {
      final periodeSnap = await FirebaseService.periode.get();

      final periods = periodeSnap.docs
          .map((doc) {
            final data = (doc.data() as Map<String, dynamic>?) ?? {};
            return (data['nama'] ?? doc.id).toString().trim();
          })
          .where((p) => p.isNotEmpty)
          .toList()
        ..sort((a, b) => b.compareTo(a));

      if (periods.isNotEmpty) {
        activePeriode = periods.first;
      }
    }

    final hasilQuery = activePeriode == null || activePeriode.isEmpty
        ? FirebaseService.hasil
        : FirebaseService.hasil.where('periode', isEqualTo: activePeriode);

    final hasilSnap = await hasilQuery.get();
    final staffSnap = await FirebaseService.staff.get();
    final divisiSnap = await FirebaseService.divisi.get();

    final staffMap = {
      for (final doc in staffSnap.docs)
        doc.id: (doc.data() as Map<String, dynamic>?) ?? {},
    };

    final divisiMap = {
      for (final doc in divisiSnap.docs)
        doc.id: (doc.data() as Map<String, dynamic>?) ?? {},
    };

    final rows = hasilSnap.docs.map((doc) {
      final data = (doc.data() as Map<String, dynamic>?) ?? {};

      final staffId = data['staff_id']?.toString() ?? '';
      final divisiId = data['divisi_id']?.toString() ?? '';

      final nestedStaff = data['staff'] is Map<String, dynamic>
          ? data['staff'] as Map<String, dynamic>
          : <String, dynamic>{};

      final nestedDivisi = data['divisi'] is Map<String, dynamic>
          ? data['divisi'] as Map<String, dynamic>
          : <String, dynamic>{};

      final staffData = staffMap[staffId] ?? nestedStaff;
      final divisiData = divisiMap[divisiId] ?? nestedDivisi;

      return _RankingRow(
        staff: _cleanText(staffData['nama'], fallback: '-'),
        nim: _cleanText(staffData['nim'], fallback: '-'),
        jabatan: _cleanText(staffData['jabatan'], fallback: '-'),
        divisi: _cleanText(divisiData['nama'], fallback: '-'),
        kodeDivisi: _cleanText(divisiData['kode'], fallback: '-'),
        peringkat: _parseInt(data['peringkat']),
        nilai: _parseDouble(data['nilai_akhir']),
        terbaik: _parseBool(data['terbaik']),
      );
    }).where((row) {
      return row.staff != '-' || row.divisi != '-' || row.nilai != 0.0;
    }).toList();

    rows.sort((a, b) {
      final divisiCompare = a.divisi.compareTo(b.divisi);
      if (divisiCompare != 0) return divisiCompare;

      final rankA = a.peringkat <= 0 ? 999999 : a.peringkat;
      final rankB = b.peringkat <= 0 ? 999999 : b.peringkat;
      final rankCompare = rankA.compareTo(rankB);
      if (rankCompare != 0) return rankCompare;

      return b.nilai.compareTo(a.nilai);
    });

    return _RankingContext(
      periode: activePeriode ?? '-',
      rows: rows,
    );
  }

  String _localAnswer(String message, _RankingContext context) {
    final msg = message.toLowerCase().trim();

    if (msg.isEmpty) {
      return 'Silakan ketik pertanyaan terlebih dahulu. Kamu bisa bertanya tentang ranking staff, divisi, nilai akhir, atau metode MABAC.';
    }

    if (_isGreeting(msg)) {
      return 'Halo! Saya **HIMATIK-AI**, asisten untuk membantu membaca hasil SPK HIMATIK.\n\n'
          '📌 **Data yang tersedia**\n'
          'Periode: **${context.periode}**\n'
          'Total data ranking: **${context.rows.length}**\n\n'
          'Kamu bisa bertanya seperti:\n'
          '• Siapa staff terbaik di Biro Kreatif?\n'
          '• Top 3 Biro Kesekretariatan\n'
          '• Jelaskan metode MABAC';
    }

    if (msg.contains('mabac') || msg.contains('metode')) {
      return '📘 **Penjelasan Metode MABAC**\n\n'
          'MABAC digunakan untuk menentukan ranking staff berdasarkan beberapa kriteria penilaian.\n\n'
          '**Alur sederhananya:**\n'
          '1. Sistem mengumpulkan nilai setiap staff berdasarkan kriteria.\n'
          '2. Nilai tersebut dinormalisasi agar bisa dibandingkan secara adil.\n'
          '3. Setiap nilai dikalikan dengan bobot kriteria.\n'
          '4. Sistem menentukan batas pembanding atau **BAA**.\n'
          '5. Setiap staff dihitung jaraknya terhadap BAA.\n'
          '6. Nilai akhir digunakan untuk menentukan urutan ranking.\n\n'
          'Kesimpulannya, staff dengan **nilai akhir paling tinggi** menjadi kandidat terbaik pada divisinya.';
    }

    if (context.rows.isEmpty) {
      return '📭 **Belum ada data ranking**\n\n'
          'Periode: **${context.periode}**\n\n'
          'Data ranking belum tersedia. Silakan isi penilaian terlebih dahulu, lalu klik **Hitung MABAC** agar hasil ranking dan detail matriks tersimpan.';
    }

    final filteredRows = _filterRowsByQuestion(msg, context.rows);
    final sortedRows = _sortBestFirst(filteredRows);
    final scopeName = _getScopeName(filteredRows, context.rows);

    if (msg.contains('top 3') || msg.contains('top tiga')) {
      final rows = sortedRows.take(3).toList();

      return '📌 **Top 3 Ranking $scopeName**\n'
          'Periode: **${context.periode}**\n\n'
          '${_formatRowsReadable(rows)}\n\n'
          'Catatan: urutan di atas dihitung berdasarkan nilai akhir metode MABAC.';
    }

    if (msg.contains('top') ||
        msg.contains('ranking') ||
        msg.contains('peringkat') ||
        msg.contains('hasil')) {
      final rows = sortedRows.take(5).toList();

      return '📌 **Ranking $scopeName**\n'
          'Periode: **${context.periode}**\n\n'
          '${_formatRowsReadable(rows)}\n\n'
          'Catatan: semakin tinggi nilai akhir, semakin baik posisi staff dalam ranking.';
    }

    if (msg.contains('terbaik') ||
        msg.contains('tertinggi') ||
        msg.contains('nilai tertinggi')) {
      final best = sortedRows.first;

      return '🏆 **Staff Terbaik $scopeName**\n'
          'Periode: **${context.periode}**\n\n'
          '🥇 **${best.staff}**\n'
          'Divisi: ${best.divisi}\n'
          'Jabatan: ${best.jabatan}\n'
          'Nilai akhir: **${_formatScore(best.nilai)}**\n\n'
          'Interpretasi: staff tersebut menempati posisi tertinggi berdasarkan hasil perhitungan MABAC pada data yang tersedia.';
    }

    if (msg.contains('jumlah') || msg.contains('berapa')) {
      return '📊 **Ringkasan Data Ranking**\n\n'
          'Periode: **${context.periode}**\n'
          'Total data ranking: **${context.rows.length}**\n'
          'Jumlah divisi yang memiliki ranking: **${_countDivisi(context.rows)}**\n\n'
          'Kamu bisa bertanya lebih spesifik, misalnya “Top 3 Biro Kreatif” atau “Siapa staff terbaik di Departemen Kerohanian?”.';
    }

    final bestPerDivisi = _bestPerDivisi(context.rows).take(5).toList();

    return '📌 **Ringkasan HIMATIK SPK**\n'
        'Periode: **${context.periode}**\n\n'
        'Berikut beberapa staff terbaik dari masing-masing divisi:\n\n'
        '${_formatRowsReadable(bestPerDivisi)}\n\n'
        'Kamu juga bisa bertanya lebih spesifik, misalnya:\n'
        '• Siapa staff terbaik di Biro Kreatif?\n'
        '• Top 3 Departemen Kerohanian\n'
        '• Jelaskan metode MABAC';
  }

  bool _isGreeting(String msg) {
    return msg == 'halo' ||
        msg == 'hai' ||
        msg == 'hello' ||
        msg == 'helo' ||
        msg == 'assalamualaikum' ||
        msg == 'tes';
  }

  List<_RankingRow> _filterRowsByQuestion(String msg, List<_RankingRow> rows) {
    for (final row in rows) {
      final divisiName = row.divisi.toLowerCase();
      final divisiCode = row.kodeDivisi.toLowerCase();

      if (divisiName != '-' && msg.contains(divisiName)) {
        return rows.where((x) => x.divisi == row.divisi).toList();
      }

      if (divisiCode != '-' && msg.contains(divisiCode)) {
        return rows.where((x) => x.kodeDivisi == row.kodeDivisi).toList();
      }
    }

    final aliases = <String, List<String>>{
      'kreatif': ['kreatif', 'krtf', 'biro kreatif'],
      'kesekretariatan': [
        'kesekretariatan',
        'sekretariat',
        'kstr',
        'biro kesekretariatan',
      ],
      'kerohanian': [
        'kerohanian',
        'rohis',
        'departemen kerohanian',
      ],
      'pendidikan': [
        'pendidikan',
        'teknologi',
        'pendidikan dan teknologi',
        'departemen pendidikan',
        'departemen pendidikan dan teknologi',
      ],
      'sosial': [
        'sosial',
        'social',
        'politik',
        'sospol',
        'sosial politik',
        'social politik',
        'departemen sosial politik',
        'departemen social politik',
      ],
      'ksma': ['ksma'],
      'bph': ['bph'],
    };

    for (final entry in aliases.entries) {
      final isMentioned = entry.value.any(msg.contains);
      if (!isMentioned) continue;

      final key = entry.key;

      final filtered = rows.where((row) {
        final divisiName = row.divisi.toLowerCase();
        final divisiCode = row.kodeDivisi.toLowerCase();

        return divisiName.contains(key) ||
            divisiCode.contains(key) ||
            entry.value.any(
              (alias) =>
                  divisiName.contains(alias) || divisiCode.contains(alias),
            );
      }).toList();

      if (filtered.isNotEmpty) {
        return filtered;
      }
    }

    return rows;
  }

  List<_RankingRow> _sortBestFirst(List<_RankingRow> rows) {
    final sorted = [...rows];

    sorted.sort((a, b) {
      final rankA = a.peringkat <= 0 ? 999999 : a.peringkat;
      final rankB = b.peringkat <= 0 ? 999999 : b.peringkat;

      final rankCompare = rankA.compareTo(rankB);
      if (rankCompare != 0) return rankCompare;

      return b.nilai.compareTo(a.nilai);
    });

    return sorted;
  }

  List<_RankingRow> _bestPerDivisi(List<_RankingRow> rows) {
    final grouped = <String, List<_RankingRow>>{};

    for (final row in rows) {
      final key = row.kodeDivisi != '-' ? row.kodeDivisi : row.divisi;
      grouped.putIfAbsent(key, () => []).add(row);
    }

    final result = <_RankingRow>[];

    for (final group in grouped.values) {
      result.add(_sortBestFirst(group).first);
    }

    result.sort((a, b) => a.divisi.compareTo(b.divisi));
    return result;
  }

  int _countDivisi(List<_RankingRow> rows) {
    final divisiSet = <String>{};

    for (final row in rows) {
      if (row.divisi != '-') {
        divisiSet.add(row.divisi);
      }
    }

    return divisiSet.length;
  }

  String _getScopeName(
      List<_RankingRow> filteredRows, List<_RankingRow> allRows) {
    if (filteredRows.isEmpty || filteredRows.length == allRows.length) {
      return 'Semua Divisi';
    }

    final divisi = filteredRows.first.divisi;
    if (divisi == '-') return 'Divisi Terkait';

    return divisi;
  }

  String _formatRowsReadable(List<_RankingRow> rows) {
    if (rows.isEmpty) return '- Tidak ada data.';

    return rows.map((row) {
      final rank = row.peringkat <= 0 ? '-' : row.peringkat.toString();

      return '$rank. **${row.staff}**\n'
          '   ${row.kodeDivisi} • ${row.jabatan} • nilai **${_formatScore(row.nilai)}**';
    }).join('\n\n');
  }

  String _formatScore(double value) {
    return value.toStringAsFixed(4);
  }

  static String _cleanText(dynamic value, {String fallback = ''}) {
    final text = value?.toString().trim() ?? '';

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return fallback;
    }

    return text;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value.toString()) ?? 0;
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is num) return value.toDouble();

    return double.tryParse(value.toString()) ?? 0.0;
  }

  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is num) return value == 1;

    final text = value.toString().toLowerCase().trim();
    return text == 'true' || text == '1' || text == 'ya' || text == 'yes';
  }
}

class _RankingContext {
  final String periode;
  final List<_RankingRow> rows;

  const _RankingContext({
    required this.periode,
    required this.rows,
  });

  String get promptContext {
    if (rows.isEmpty) {
      return 'Belum ada data hasil ranking untuk periode $periode.';
    }

    return 'Periode: $periode\n${rows.map((row) {
      return '${row.peringkat}. ${row.staff} (${row.nim}) - ${row.jabatan} - ${row.divisi}/${row.kodeDivisi} - nilai ${row.nilai.toStringAsFixed(4)}';
    }).join('\n')}';
  }
}

class _RankingRow {
  final String staff;
  final String nim;
  final String jabatan;
  final String divisi;
  final String kodeDivisi;
  final int peringkat;
  final double nilai;
  final bool terbaik;

  const _RankingRow({
    required this.staff,
    required this.nim,
    required this.jabatan,
    required this.divisi,
    required this.kodeDivisi,
    required this.peringkat,
    required this.nilai,
    required this.terbaik,
  });
}

final chatbotRepositoryProvider = Provider<ChatbotRepository>(
  (ref) => ChatbotRepository(),
);
