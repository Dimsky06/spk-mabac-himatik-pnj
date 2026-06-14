// lib/features/penilaian/screens/penilaian_form_screen.dart

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/firebase/firebase_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../kriteria/data/models/kriteria_model.dart';
import '../../kriteria/data/repositories/kriteria_repository.dart';
import '../../staff/data/models/staff_model.dart';
import '../../staff/data/repositories/staff_repository.dart';
import '../data/repositories/penilaian_repository.dart';

class PenilaianFormScreen extends ConsumerStatefulWidget {
  final StaffModel? preselectedStaff;
  final String? preselectedPeriode;

  const PenilaianFormScreen({
    super.key,
    this.preselectedStaff,
    this.preselectedPeriode,
  });

  @override
  ConsumerState<PenilaianFormScreen> createState() =>
      _PenilaianFormScreenState();
}

class _PenilaianFormScreenState extends ConsumerState<PenilaianFormScreen> {
  StaffModel? _selectedStaff;
  final _periodeCtrl = TextEditingController();

  // kriteriaId -> nilai (1-5)
  final Map<String, int> _nilaiMap = {};

  bool _loading = false;
  bool _loadingExisting = false;
  bool _hasExistingData = false;

  String? _error;
  String? _lastLoadedKey;
  Timer? _periodeDebounce;

  static const _skalaLabels = {
    1: 'Sangat Kurang',
    2: 'Kurang',
    3: 'Cukup',
    4: 'Baik',
    5: 'Sangat Baik',
  };

  @override
  void initState() {
    super.initState();

    _selectedStaff = widget.preselectedStaff;
    _periodeCtrl.text = widget.preselectedPeriode ?? _defaultPeriode();

    _periodeCtrl.addListener(_onPeriodeChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadExistingPenilaian();
    });
  }

  String _defaultPeriode() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _periodeDebounce?.cancel();
    _periodeCtrl.removeListener(_onPeriodeChanged);
    _periodeCtrl.dispose();
    super.dispose();
  }

  void _onPeriodeChanged() {
    _periodeDebounce?.cancel();

    _periodeDebounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      _loadExistingPenilaian();
    });
  }

  String _currentLoadKey() {
    final staffId = _selectedStaff?.id ?? '';
    final periode = _periodeCtrl.text.trim();

    return '$staffId|$periode';
  }

  Future<void> _loadExistingPenilaian({bool force = false}) async {
    final staff = _selectedStaff;
    final periode = _periodeCtrl.text.trim();

    if (staff == null || periode.isEmpty) {
      if (!mounted) return;

      setState(() {
        _nilaiMap.clear();
        _hasExistingData = false;
        _lastLoadedKey = null;
      });

      return;
    }

    final key = _currentLoadKey();

    if (!force && _lastLoadedKey == key) {
      return;
    }

    setState(() {
      _loadingExisting = true;
      _error = null;
      _lastLoadedKey = key;
    });

    try {
      final list = await ref.read(penilaianRepositoryProvider).getAll(
            periode: periode,
            staffId: staff.id,
          );

      if (!mounted) return;

      final latest = list.isNotEmpty ? list.first : null;
      final entries = latest?['penilaian'] as List? ?? [];

      final loadedValues = <String, int>{};

      for (final entry in entries) {
        if (entry is! Map) continue;

        final kriteriaId = entry['kriteria_id']?.toString() ?? '';
        final nilaiRaw = entry['nilai'];

        int nilai = 0;

        if (nilaiRaw is int) {
          nilai = nilaiRaw;
        } else if (nilaiRaw is num) {
          nilai = nilaiRaw.toInt();
        } else {
          nilai = int.tryParse(nilaiRaw?.toString() ?? '') ?? 0;
        }

        if (kriteriaId.isNotEmpty && nilai >= 1 && nilai <= 5) {
          loadedValues[kriteriaId] = nilai;
        }
      }

      setState(() {
        _nilaiMap
          ..clear()
          ..addAll(loadedValues);

        _hasExistingData = loadedValues.isNotEmpty;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = parseFirebaseError(e);
        _hasExistingData = false;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingExisting = false;
        });
      }
    }
  }

  Future<void> _submit(List<KriteriaModel> kriteriaList) async {
    if (_selectedStaff == null) {
      setState(() => _error = 'Pilih staff terlebih dahulu');
      return;
    }

    if (_periodeCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Isi periode terlebih dahulu');
      return;
    }

    if (_nilaiMap.length < kriteriaList.length) {
      setState(
        () => _error =
            'Isi semua ${kriteriaList.length} kriteria sebelum menyimpan',
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final entries = kriteriaList.map((k) {
        final val = _nilaiMap[k.id] ?? 3;

        return PenilaianEntry(
          kriteriaId: k.id,
          labelNilai: _skalaLabels[val] ?? 'Cukup',
          nilai: val,
        );
      }).toList();

      await ref.read(penilaianRepositoryProvider).store(
            staffId: _selectedStaff!.id,
            periode: _periodeCtrl.text.trim(),
            entries: entries,
          );

      ref.invalidate(
        penilaianStatusProvider(_periodeCtrl.text.trim()),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _hasExistingData
                  ? 'Penilaian berhasil diperbarui!'
                  : 'Penilaian berhasil disimpan!',
            ),
          ),
        );

        context.pop(true);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _error = parseFirebaseError(e));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  StaffModel? _findDropdownValue(List<StaffModel> list) {
    final selected = _selectedStaff;

    if (selected == null) return null;

    for (final staff in list) {
      if (staff.id == selected.id) {
        return staff;
      }
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final staffAsync = ref.watch(staffListProvider);
    final kriteriaAsync = ref.watch(kriteriaListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Penilaian'),
      ),
      body: kriteriaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          title: 'Gagal memuat kriteria',
          subtitle: parseFirebaseError(e),
          onRetry: () => ref.invalidate(kriteriaListProvider),
        ),
        data: (kriteriaList) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.red),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_loadingExisting) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.25),
                      ),
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Memuat histori penilaian staff...',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_hasExistingData && !_loadingExisting) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.green.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.green.withOpacity(0.25),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.history_rounded,
                          color: AppColors.green,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Histori penilaian ditemukan. Nilai lama sudah dimuat dan dapat diperbarui.',
                            style: TextStyle(
                              color: AppColors.green,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _sectionTitle('Pilih Staff'),
                staffAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text(
                    parseFirebaseError(e),
                    style: const TextStyle(color: AppColors.red),
                  ),
                  data: (list) {
                    final aktif = list.where((s) => s.aktif).toList();
                    final dropdownValue = _findDropdownValue(aktif);

                    return DropdownButtonFormField<StaffModel>(
                      value: dropdownValue,
                      dropdownColor: AppColors.surface,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Pilih staff',
                      ),
                      hint: const Text(
                        'Pilih staff',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                      isExpanded: true,
                      items: aktif.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text(
                            '${s.nama} (${s.divisi?.kode ?? '-'})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (v) {
                        setState(() {
                          _selectedStaff = v;
                          _nilaiMap.clear();
                          _hasExistingData = false;
                          _lastLoadedKey = null;
                          _error = null;
                        });

                        _loadExistingPenilaian(force: true);
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),
                _sectionTitle('Periode (YYYY-MM)'),
                TextFormField(
                  controller: _periodeCtrl,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Contoh: 2026-06',
                    prefixIcon: Icon(
                      Icons.calendar_month_outlined,
                      color: AppColors.textMuted,
                    ),
                  ),
                  onFieldSubmitted: (_) {
                    _loadExistingPenilaian(force: true);
                  },
                ),
                const SizedBox(height: 24),
                _sectionTitle(
                  'Penilaian Kriteria (${_nilaiMap.length}/${kriteriaList.length} diisi)',
                ),
                const SizedBox(height: 4),
                const Text(
                  '1 = Sangat Kurang  ·  3 = Cukup  ·  5 = Sangat Baik',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),
                ...kriteriaList.map(
                  (k) => _KriteriaInput(
                    kriteria: k,
                    currentVal: _nilaiMap[k.id],
                    onChanged: (v) {
                      setState(() {
                        _nilaiMap[k.id] = v;
                        _error = null;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 32),
                _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                        onPressed: () => _submit(kriteriaList),
                        child: Text(
                          _hasExistingData
                              ? 'Perbarui Penilaian'
                              : 'Simpan Penilaian',
                        ),
                      ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _KriteriaInput extends StatelessWidget {
  final KriteriaModel kriteria;
  final int? currentVal;
  final ValueChanged<int> onChanged;

  const _KriteriaInput({
    required this.kriteria,
    required this.currentVal,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: currentVal != null
              ? AppColors.primary.withOpacity(0.4)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  kriteria.kode,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  kriteria.nama,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (currentVal != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _valColor(currentVal!).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$currentVal/5',
                    style: TextStyle(
                      color: _valColor(currentVal!),
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(
              5,
              (i) {
                final value = i + 1;
                final selected = currentVal == value;

                return Expanded(
                  child: GestureDetector(
                    onTap: () => onChanged(value),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: 38,
                      decoration: BoxDecoration(
                        color: selected ? _valColor(value) : AppColors.surface2,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: selected ? _valColor(value) : AppColors.border,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$value',
                        style: TextStyle(
                          color: selected ? Colors.white : AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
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

  Color _valColor(int v) {
    switch (v) {
      case 1:
        return AppColors.red;
      case 2:
        return const Color(0xFFFC8181);
      case 3:
        return AppColors.gold;
      case 4:
        return const Color(0xFF68D391);
      case 5:
        return AppColors.green;
      default:
        return AppColors.textMuted;
    }
  }
}
