// lib/features/penilaian/screens/penilaian_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/repositories/penilaian_repository.dart';
import '../../staff/data/repositories/staff_repository.dart';
import '../../staff/data/models/staff_model.dart';
import '../../hasil/data/repositories/hasil_repository.dart';
import '../../divisi/data/repositories/divisi_repository.dart';
import '../../../core/firebase/firebase_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/stat_card.dart';

String _defaultPeriode() {
  final now = DateTime.now();
  return '${now.year}-${now.month.toString().padLeft(2, '0')}';
}

final _penilaianPeriodeProvider =
    StateProvider<String>((ref) => _defaultPeriode());
final _penilaianDivisiProvider = StateProvider<String?>((ref) => null);

class PenilaianListScreen extends ConsumerWidget {
  const PenilaianListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodeAsync = ref.watch(periodeListProvider);
    final divisiAsync = ref.watch(divisiListProvider);
    final selectedPeriode = ref.watch(_penilaianPeriodeProvider);
    final selectedDivisi = ref.watch(_penilaianDivisiProvider);
    final staffAsync = ref.watch(staffListProvider);
    final statusAsync = ref.watch(penilaianStatusProvider(selectedPeriode));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Penilaian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calculate_outlined),
            tooltip: 'Hitung MABAC',
            onPressed: selectedPeriode.trim().isEmpty
                ? null
                : () => _confirmHitung(context, ref, selectedPeriode),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(
              children: [
                periodeAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) =>
                      _periodeDropdown(ref, [selectedPeriode], selectedPeriode),
                  data: (list) {
                    final items = <String>{
                      selectedPeriode,
                      _defaultPeriode(),
                      ...list
                    }.toList()
                      ..sort((a, b) => b.compareTo(a));
                    return _periodeDropdown(ref, items, selectedPeriode);
                  },
                ),
                const SizedBox(height: 10),
                divisiAsync.when(
                  loading: () => const SizedBox(),
                  error: (_, __) => const SizedBox(),
                  data: (list) {
                    return DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedDivisi != null &&
                              list.any((d) => d.id == selectedDivisi)
                          ? selectedDivisi
                          : null,
                      dropdownColor: AppColors.surface,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Filter Divisi',
                        prefixIcon: Icon(Icons.groups_2_outlined,
                            color: AppColors.textMuted),
                      ),
                      hint: const Text('Semua divisi',
                          style: TextStyle(color: AppColors.textMuted)),
                      items: [
                        const DropdownMenuItem<String>(
                            value: null, child: Text('Semua divisi')),
                        ...list.map((d) => DropdownMenuItem(
                              value: d.id,
                              child: Text('${d.kode} - ${d.nama}',
                                  overflow: TextOverflow.ellipsis),
                            )),
                      ],
                      onChanged: (v) =>
                          ref.read(_penilaianDivisiProvider.notifier).state = v,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: staffAsync.when(
              loading: () => const LoadingShimmerList(),
              error: (e, _) => EmptyState(
                title: 'Gagal memuat staff',
                subtitle: parseFirebaseError(e),
                onRetry: () => ref.invalidate(staffListProvider),
              ),
              data: (list) {
                final aktif = list.where((s) {
                  final aktifStaff = s.aktif;
                  final matchDivisi = selectedDivisi == null ||
                      selectedDivisi.isEmpty ||
                      s.divisiId == selectedDivisi;
                  return aktifStaff && matchDivisi;
                }).toList();

                if (aktif.isEmpty) {
                  return const EmptyState(
                    title: 'Tidak ada staff aktif pada filter ini',
                    icon: Icons.people_outline,
                  );
                }

                return statusAsync.when(
                  loading: () => const LoadingShimmerList(),
                  error: (_, __) => _staffList(
                      context, ref, aktif, selectedPeriode, const {}),
                  data: (statusMap) => _staffList(
                      context, ref, aktif, selectedPeriode, statusMap),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final ok = await context.push<bool>('/penilaian/input',
              extra: {'periode': selectedPeriode});
          if (ok == true) {
            ref.invalidate(staffListProvider);
            ref.invalidate(penilaianStatusProvider(selectedPeriode));
            ref.invalidate(periodeListProvider);
          }
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add),
        label: const Text('Input Penilaian'),
      ),
    );
  }

  Widget _periodeDropdown(
      WidgetRef ref, List<String> items, String selectedPeriode) {
    return DropdownButtonFormField<String>(
      value: items.contains(selectedPeriode) ? selectedPeriode : null,
      dropdownColor: AppColors.surface,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: const InputDecoration(
        labelText: 'Periode Penilaian',
        prefixIcon: Icon(Icons.calendar_month, color: AppColors.textMuted),
      ),
      items:
          items.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
      onChanged: (v) {
        if (v != null) ref.read(_penilaianPeriodeProvider.notifier).state = v;
      },
    );
  }

  Widget _staffList(
    BuildContext context,
    WidgetRef ref,
    List<StaffModel> staff,
    String periode,
    Map<String, bool> statusMap,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(staffListProvider);
        ref.invalidate(penilaianStatusProvider(periode));
        ref.invalidate(periodeListProvider);
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
        itemCount: staff.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (ctx, i) => _StaffPenilaianTile(
          staff: staff[i],
          periode: periode,
          sudahDinilai: statusMap[staff[i].id] == true,
        ),
      ),
    );
  }

  void _confirmHitung(BuildContext context, WidgetRef ref, String periode) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Hitung MABAC',
            style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'Proses perhitungan MABAC untuk periode $periode?\n\nHasil sebelumnya akan ditimpa dan detail matriks akan disimpan.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
            onPressed: () async {
              Navigator.pop(context);
              try {
                await ref.read(hasilRepositoryProvider).hitungMabac(periode);
                ref.invalidate(hasilProvider);
                ref.invalidate(periodeListProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text(
                            'Perhitungan MABAC dan detail matriks berhasil disimpan!')),
                  );
                  context.push('/hasil');
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content:
                            Text(e.toString().replaceFirst('Exception: ', '')),
                        backgroundColor: AppColors.red),
                  );
                }
              }
            },
            child: const Text('Hitung Sekarang',
                style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }
}

class _StaffPenilaianTile extends StatelessWidget {
  final StaffModel staff;
  final String periode;
  final bool sudahDinilai;

  const _StaffPenilaianTile({
    required this.staff,
    required this.periode,
    required this.sudahDinilai,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/penilaian/input',
          extra: {'staff': staff, 'periode': periode}),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: sudahDinilai
                ? AppColors.green.withOpacity(0.45)
                : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppColors.primary.withOpacity(0.2),
              child: Text(
                staff.nama.isNotEmpty ? staff.nama[0].toUpperCase() : '?',
                style: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(staff.nama,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500)),
                  Text('${staff.nim} · ${staff.jabatan}',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11)),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (sudahDinilai ? AppColors.green : AppColors.gold)
                          .withOpacity(0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          sudahDinilai
                              ? Icons.check_circle
                              : Icons.pending_actions,
                          size: 12,
                          color:
                              sudahDinilai ? AppColors.green : AppColors.gold,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          sudahDinilai ? 'Sudah dinilai' : 'Belum dinilai',
                          style: TextStyle(
                            color:
                                sudahDinilai ? AppColors.green : AppColors.gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
