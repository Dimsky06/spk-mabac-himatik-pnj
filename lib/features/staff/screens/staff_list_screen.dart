// lib/features/staff/screens/staff_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/firebase/firebase_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/stat_card.dart';
import '../data/models/staff_model.dart';
import '../data/repositories/staff_repository.dart';

final _searchQueryProvider = StateProvider<String>((ref) => '');

class StaffListScreen extends ConsumerWidget {
  const StaffListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffAsync = ref.watch(staffListProvider);
    final query = ref.watch(_searchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Staff'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () async {
              final ok = await context.push<bool>('/staff/form');
              if (ok == true) ref.invalidate(staffListProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Cari nama / NIM / jabatan...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textMuted,
                ),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textMuted,
                        ),
                        onPressed: () =>
                            ref.read(_searchQueryProvider.notifier).state = '',
                      )
                    : null,
              ),
              onChanged: (v) =>
                  ref.read(_searchQueryProvider.notifier).state = v,
            ),
          ),
          const SizedBox(height: 12),

          Expanded(
            child: staffAsync.when(
              loading: () => const LoadingShimmerList(),
              error: (e, _) => EmptyState(
                title: 'Gagal memuat data staff',
                subtitle: parseFirebaseError(e),
                icon: Icons.error_outline,
                onRetry: () => ref.invalidate(staffListProvider),
              ),
              data: (list) {
                final q = query.toLowerCase().trim();

                final filtered = q.isEmpty
                    ? list
                    : list.where((s) {
                        final divisiNama = s.divisi?.nama.toLowerCase() ?? '';
                        return s.nama.toLowerCase().contains(q) ||
                            s.nim.toLowerCase().contains(q) ||
                            s.jabatan.toLowerCase().contains(q) ||
                            divisiNama.contains(q);
                      }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    title: 'Tidak ada staff ditemukan',
                    subtitle: 'Coba kata kunci lain',
                    icon: Icons.people_outline,
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(staffListProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) => _StaffCard(
                      staff: filtered[i],
                      ref: ref,
                    ),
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

class _StaffCard extends StatelessWidget {
  final StaffModel staff;
  final WidgetRef ref;

  const _StaffCard({
    required this.staff,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final initial =
        staff.nama.trim().isNotEmpty ? staff.nama.trim()[0].toUpperCase() : '?';

    final divisiNama = staff.divisi?.nama ?? '-';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withOpacity(0.2),
          child: Text(
            initial,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          staff.nama,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                staff.nim,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 135),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        staff.jabatan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      divisiNama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      softWrap: false,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        trailing: PopupMenuButton<String>(
          color: AppColors.surface,
          icon: const Icon(
            Icons.more_vert,
            color: AppColors.textMuted,
          ),
          onSelected: (val) async {
            if (val == 'edit') {
              final ok = await context.push<bool>('/staff/form', extra: staff);
              if (ok == true) ref.invalidate(staffListProvider);
            } else if (val == 'delete') {
              _confirmDelete(context, ref, staff);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(
                    Icons.edit_outlined,
                    size: 18,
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
                    size: 18,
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
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, StaffModel staff) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Hapus Staff',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: Text(
          'Hapus ${staff.nama}? Tindakan ini tidak dapat dibatalkan.',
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
                await ref.read(staffRepositoryProvider).delete(staff.id);
                ref.invalidate(staffListProvider);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Staff berhasil dihapus'),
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
