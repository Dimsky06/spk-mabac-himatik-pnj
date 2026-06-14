// lib/features/divisi/screens/divisi_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/firebase/firebase_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../dashboard/data/repositories/dashboard_repository.dart';
import '../data/models/divisi_model.dart';
import '../data/repositories/divisi_repository.dart';

class DivisiListScreen extends ConsumerWidget {
  const DivisiListScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(divisiListProvider);
    ref.invalidate(dashboardProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final divisiAsync = ref.watch(divisiListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Divisi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Tambah Divisi',
            onPressed: () async {
              final ok = await context.push<bool>('/divisi/form');

              if (ok == true) {
                ref.invalidate(divisiListProvider);
                ref.invalidate(dashboardProvider);
              }
            },
          ),
        ],
      ),
      body: divisiAsync.when(
        loading: () => const LoadingShimmerList(),
        error: (e, _) => EmptyState(
          title: 'Gagal memuat divisi',
          subtitle: parseFirebaseError(e),
          icon: Icons.error_outline,
          onRetry: () {
            ref.invalidate(divisiListProvider);
            ref.invalidate(dashboardProvider);
          },
        ),
        data: (list) {
          if (list.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => _refresh(ref),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 180),
                  EmptyState(
                    title: 'Belum ada divisi',
                    subtitle: 'Tambahkan data divisi terlebih dahulu.',
                    icon: Icons.domain_outlined,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) => _DivisiCard(
                divisi: list[i],
                ref: ref,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DivisiCard extends StatelessWidget {
  final DivisiModel divisi;
  final WidgetRef ref;

  const _DivisiCard({
    required this.divisi,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final kode = divisi.kode.trim().isNotEmpty ? divisi.kode.trim() : '??';
    final kodeLabel = kode.length > 4 ? kode.substring(0, 4) : kode;
    final deskripsi = (divisi.deskripsi?.trim().isNotEmpty == true)
        ? divisi.deskripsi!.trim()
        : kode;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text(
                kodeLabel.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    divisi.nama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    deskripsi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: divisi.aktif
                    ? AppColors.green.withOpacity(0.15)
                    : AppColors.red.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                divisi.aktif ? 'Aktif' : 'Nonaktif',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: divisi.aktif ? AppColors.green : AppColors.red,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 2),
            PopupMenuButton<String>(
              color: AppColors.surface,
              icon: const Icon(
                Icons.more_vert,
                color: AppColors.textMuted,
                size: 20,
              ),
              onSelected: (val) async {
                if (val == 'edit') {
                  final ok = await context.push<bool>(
                    '/divisi/form',
                    extra: divisi,
                  );

                  if (ok == true) {
                    ref.invalidate(divisiListProvider);
                    ref.invalidate(dashboardProvider);
                  }
                } else if (val == 'delete') {
                  _confirmDelete(context, ref);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Edit',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        size: 16,
                        color: AppColors.red,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Hapus',
                        style: TextStyle(color: AppColors.red),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Hapus Divisi',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: Text(
          'Hapus divisi "${divisi.nama}"? Semua staff dalam divisi ini akan terpengaruh.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
            ),
            onPressed: () async {
              Navigator.pop(context);

              try {
                await ref.read(divisiRepositoryProvider).delete(divisi.id);

                ref.invalidate(divisiListProvider);
                ref.invalidate(dashboardProvider);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Divisi berhasil dihapus'),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(parseFirebaseError(e)),
                      backgroundColor: AppColors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
