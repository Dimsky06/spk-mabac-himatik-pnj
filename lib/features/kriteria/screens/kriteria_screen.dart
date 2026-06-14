import '../../../core/firebase/firebase_service.dart';
// lib/features/kriteria/screens/kriteria_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/repositories/kriteria_repository.dart';
import '../data/models/kriteria_model.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/stat_card.dart';

class KriteriaScreen extends ConsumerWidget {
  const KriteriaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kriteriaAsync = ref.watch(kriteriaListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kriteria Penilaian')),
      body: kriteriaAsync.when(
        loading: () => const LoadingShimmerList(),
        error: (e, _) => EmptyState(
          title: 'Gagal memuat kriteria',
          subtitle: parseFirebaseError(e),
          onRetry: () => ref.invalidate(kriteriaListProvider),
        ),
        data: (list) {
          final totalBobot =
              list.fold(0.0, (sum, k) => sum + k.bobot);

          return Column(
            children: [
              // Total bobot info
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (totalBobot - 1.0).abs() < 0.01
                        ? AppColors.green.withOpacity(0.4)
                        : AppColors.red.withOpacity(0.4),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      (totalBobot - 1.0).abs() < 0.01
                          ? Icons.check_circle_outline
                          : Icons.warning_amber_outlined,
                      color: (totalBobot - 1.0).abs() < 0.01
                          ? AppColors.green
                          : AppColors.red,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Bobot: ${totalBobot.toStringAsFixed(4)}',
                          style: TextStyle(
                            color: (totalBobot - 1.0).abs() < 0.01
                                ? AppColors.green
                                : AppColors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Text('Idealnya jumlah bobot = 1.00',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => ref.invalidate(kriteriaListProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) => _KriteriaCard(
                      kriteria: list[i],
                      ref: ref,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KriteriaCard extends StatelessWidget {
  final KriteriaModel kriteria;
  final WidgetRef ref;
  const _KriteriaCard({required this.kriteria, required this.ref});

  @override
  Widget build(BuildContext context) {
    final isBenefit = kriteria.tipe == 'benefit';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          // Kode badge
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Text(kriteria.kode,
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kriteria.nama,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    // Tipe
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: isBenefit
                            ? AppColors.green.withOpacity(0.12)
                            : AppColors.red.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isBenefit ? 'Benefit ↑' : 'Cost ↓',
                        style: TextStyle(
                            color: isBenefit
                                ? AppColors.green
                                : AppColors.red,
                            fontSize: 10,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Bobot bar
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bobot: ${kriteria.bobotPercent}',
                              style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11)),
                          const SizedBox(height: 3),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: kriteria.bobot.clamp(0.0, 1.0),
                              backgroundColor:
                                  AppColors.surface2,
                              valueColor:
                                  const AlwaysStoppedAnimation(
                                      AppColors.primary),
                              minHeight: 4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Edit button
          IconButton(
            icon: const Icon(Icons.edit_outlined,
                color: AppColors.textMuted, size: 18),
            onPressed: () => _showEditDialog(context, ref),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, WidgetRef ref) {
    final bobotCtrl = TextEditingController(
        text: kriteria.bobot.toStringAsFixed(4));
    String tipe = kriteria.tipe;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Edit ${kriteria.kode} - ${kriteria.nama}',
              style: const TextStyle(
                  color: AppColors.textPrimary, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Bobot (0.00 - 1.00)',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(height: 6),
              TextField(
                controller: bobotCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true),
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          const BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          const BorderSide(color: AppColors.border)),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Tipe Kriteria',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 12)),
              const SizedBox(height: 6),
              Row(
                children: [
                  _TipeBtn(
                    label: 'Benefit ↑',
                    selected: tipe == 'benefit',
                    color: AppColors.green,
                    onTap: () => setSt(() => tipe = 'benefit'),
                  ),
                  const SizedBox(width: 8),
                  _TipeBtn(
                    label: 'Cost ↓',
                    selected: tipe == 'cost',
                    color: AppColors.red,
                    onTap: () => setSt(() => tipe = 'cost'),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                final bobot =
                    double.tryParse(bobotCtrl.text) ?? kriteria.bobot;
                Navigator.pop(ctx);
                try {
                  await ref.read(kriteriaRepositoryProvider).update(
                    kriteria.id,
                    {'bobot': bobot, 'tipe': tipe},
                  );
                  ref.invalidate(kriteriaListProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Kriteria berhasil diperbarui')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(parseFirebaseError(e)),
                          backgroundColor: AppColors.red),
                    );
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipeBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _TipeBtn(
      {required this.label,
      required this.selected,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.2) : AppColors.surface2,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
              color: selected ? color : AppColors.border),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? color : AppColors.textMuted,
                fontWeight: FontWeight.w500,
                fontSize: 13)),
      ),
    );
  }
}


