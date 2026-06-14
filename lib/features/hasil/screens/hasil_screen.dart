// lib/features/hasil/screens/hasil_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/firebase/firebase_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/stat_card.dart';
import '../data/models/hasil_model.dart';
import '../data/repositories/hasil_repository.dart';

class HasilScreen extends ConsumerWidget {
  const HasilScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodeAsync = ref.watch(periodeListProvider);
    final selected = ref.watch(selectedPeriodeProvider);
    final hasilAsync = ref.watch(hasilProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Perankingan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(hasilProvider);
              ref.invalidate(periodeListProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Periode dropdown
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: periodeAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) => const SizedBox(),
              data: (list) {
                if (list.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.textMuted,
                          size: 16,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Belum ada data periode',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final dropdownValue = selected ?? list.first;

                if (selected == null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    final current = ref.read(selectedPeriodeProvider);
                    if (current == null && list.isNotEmpty) {
                      ref.read(selectedPeriodeProvider.notifier).state =
                          list.first;
                    }
                  });
                }

                return DropdownButtonFormField<String>(
                  value: dropdownValue,
                  dropdownColor: AppColors.surface,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Periode',
                    prefixIcon: Icon(
                      Icons.calendar_month,
                      color: AppColors.textMuted,
                    ),
                  ),
                  items: list
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text(p),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    ref.read(selectedPeriodeProvider.notifier).state = v;
                    ref.invalidate(hasilProvider);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Content
          Expanded(
            child: hasilAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => EmptyState(
                title: 'Gagal memuat hasil',
                subtitle: parseFirebaseError(e),
                icon: Icons.error_outline,
                onRetry: () => ref.invalidate(hasilProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return EmptyState(
                    title: 'Belum ada hasil perhitungan',
                    subtitle:
                        'Masuk ke menu Penilaian dan klik tombol Hitung MABAC',
                    icon: Icons.leaderboard_outlined,
                    onRetry: () => ref.invalidate(hasilProvider),
                  );
                }

                // Group by divisi
                final Map<String, List<HasilModel>> grouped = {};

                for (final h in list) {
                  final key = h.divisi?.nama ?? 'Tidak Diketahui';
                  grouped.putIfAbsent(key, () => []).add(h);
                }

                // Sort each group by peringkat
                for (final g in grouped.values) {
                  g.sort((a, b) => a.peringkat.compareTo(b.peringkat));
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(hasilProvider);
                    ref.invalidate(periodeListProvider);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: grouped.entries.map((entry) {
                      return _DivisiRankingCard(
                        periode: selected ?? '',
                        divisiNama: entry.key,
                        hasilList: entry.value,
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DivisiRankingCard extends StatefulWidget {
  final String periode;
  final String divisiNama;
  final List<HasilModel> hasilList;

  const _DivisiRankingCard({
    required this.periode,
    required this.divisiNama,
    required this.hasilList,
  });

  @override
  State<_DivisiRankingCard> createState() => _DivisiRankingCardState();
}

class _DivisiRankingCardState extends State<_DivisiRankingCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final top = widget.hasilList.first;
    final kode = top.divisi?.kode ?? '??';
    final allList = widget.hasilList;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header
          GestureDetector(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Kode badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      kode,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.divisiNama,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${allList.length} staff',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Staff terbaik preview
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            color: AppColors.gold,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            top.staff?.nama.split(' ').first ?? '-',
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        top.nilaiFormatted,
                        style: TextStyle(
                          color: top.nilaiColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(width: 4),

                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),

          // Tombol Detail Matriks
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  final periode = widget.periode.trim();
                  final divisiId = top.divisiId.trim();

                  if (periode.isEmpty || divisiId.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Periode atau divisi belum valid untuk membuka detail matriks.',
                        ),
                      ),
                    );
                    return;
                  }

                  context.push(
                    '/hasil/detail',
                    extra: {
                      'periode': periode,
                      'divisiId': divisiId,
                      'divisiNama': widget.divisiNama,
                    },
                  );
                },
                icon: const Icon(
                  Icons.architecture_rounded,
                  size: 18,
                ),
                label: const Text('Detail Matriks'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),

          // Expandable list
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Column(
              children: [
                const Divider(height: 1),
                ...allList.map((h) => _RankTile(hasil: h)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RankTile extends StatelessWidget {
  final HasilModel hasil;

  const _RankTile({required this.hasil});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppColors.border.withOpacity(0.5),
          ),
        ),
      ),
      child: Row(
        children: [
          RankBadge(hasil.peringkat),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasil.staff?.nama ?? '-',
                  style: TextStyle(
                    color: hasil.peringkat == 1
                        ? AppColors.gold
                        : AppColors.textPrimary,
                    fontWeight: hasil.peringkat == 1
                        ? FontWeight.w600
                        : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
                Text(
                  hasil.staff?.jabatan ?? '-',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          NilaiChip(hasil.nilaiAkhir),
        ],
      ),
    );
  }
}
