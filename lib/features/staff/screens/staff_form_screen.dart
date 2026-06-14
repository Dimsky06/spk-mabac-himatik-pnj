import '../../../core/firebase/firebase_service.dart';
// lib/features/staff/screens/staff_form_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/repositories/staff_repository.dart';
import '../data/models/staff_model.dart';
import '../../divisi/data/repositories/divisi_repository.dart';
import '../../divisi/data/models/divisi_model.dart';
import '../../../shared/theme/app_theme.dart';

class StaffFormScreen extends ConsumerStatefulWidget {
  final StaffModel? existingStaff;
  const StaffFormScreen({super.key, this.existingStaff});

  @override
  ConsumerState<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends ConsumerState<StaffFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _nimCtrl = TextEditingController();
  String? _selectedDivisiId;
  String _jabatan = 'Staff';
  bool _aktif = true;
  bool _loading = false;
  String? _error;

  bool get _isEdit => widget.existingStaff != null;

  final _jabatanOptions = [
    'Staff',
    'BPH',
    'Kepala',
    'Kepala Biro',
    'Kepala Departemen',
    'Ketua',
    'Sekretaris',
    'Bendahara',
  ];

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final s = widget.existingStaff!;
      _namaCtrl.text = s.nama;
      _nimCtrl.text = s.nim;
      _selectedDivisiId = s.divisiId;
      _jabatan = s.jabatan;
      _aktif = s.aktif;
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _nimCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDivisiId == null) {
      setState(() => _error = 'Pilih divisi terlebih dahulu');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = {
        'divisi_id': _selectedDivisiId,
        'nama': _namaCtrl.text.trim(),
        'nim': _nimCtrl.text.trim(),
        'jabatan': _jabatan,
        'aktif': _aktif,
      };

      if (_isEdit) {
        await ref
            .read(staffRepositoryProvider)
            .update(widget.existingStaff!.id, data);
      } else {
        await ref.read(staffRepositoryProvider).create(data);
      }

      if (mounted) context.pop(true);
    } catch (e) {
      setState(() {
        _error = parseFirebaseError(e);
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final divisiAsync = ref.watch(divisiListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Staff' : 'Tambah Staff'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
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
                  child: Text(_error!,
                      style: const TextStyle(color: AppColors.red)),
                ),
                const SizedBox(height: 16),
              ],

              // Nama
              const Text('Nama Lengkap',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _namaCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(hintText: 'Nama staff'),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              // NIM
              const Text('NIM',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nimCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(hintText: 'NIM mahasiswa'),
                keyboardType: TextInputType.number,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'NIM wajib diisi' : null,
              ),
              const SizedBox(height: 16),

              // Divisi
              const Text('Divisi',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 6),
              divisiAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Gagal muat divisi: $e',
                    style: const TextStyle(color: AppColors.red)),
                data: (list) => DropdownButtonFormField<String>(
                  value: _selectedDivisiId,
                  dropdownColor: AppColors.surface,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(hintText: 'Pilih divisi'),
                  hint: const Text('Pilih divisi',
                      style: TextStyle(color: AppColors.textMuted)),
                  items: list
                      .map((d) => DropdownMenuItem(
                            value: d.id,
                            child: Text(d.nama),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedDivisiId = v),
                ),
              ),
              const SizedBox(height: 16),

              // Jabatan
              const Text('Jabatan',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _jabatanOptions.contains(_jabatan) ? _jabatan : 'Staff',
                isExpanded: true,
                dropdownColor: AppColors.surface,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(),
                items: _jabatanOptions
                    .map((j) => DropdownMenuItem(
                          value: j,
                          child: Text(
                            j,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _jabatan = v);
                },
              ),
              const SizedBox(height: 16),

              // Status aktif
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Status Aktif',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 13)),
                        Text('Staff aktif bisa dinilai',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 11)),
                      ],
                    ),
                  ),
                  Switch(
                    value: _aktif,
                    onChanged: (v) => setState(() => _aktif = v),
                    activeColor: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 32),

              _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _save,
                      child:
                          Text(_isEdit ? 'Simpan Perubahan' : 'Tambah Staff'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
