// lib/features/divisi/screens/divisi_form_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/firebase/firebase_service.dart';
import '../../../shared/theme/app_theme.dart';
import '../../dashboard/data/repositories/dashboard_repository.dart';
import '../data/models/divisi_model.dart';
import '../data/repositories/divisi_repository.dart';

class DivisiFormScreen extends ConsumerStatefulWidget {
  final DivisiModel? existing;

  const DivisiFormScreen({
    super.key,
    this.existing,
  });

  @override
  ConsumerState<DivisiFormScreen> createState() => _DivisiFormScreenState();
}

class _DivisiFormScreenState extends ConsumerState<DivisiFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _kodeCtrl = TextEditingController();
  final _deskCtrl = TextEditingController();

  bool _aktif = true;
  bool _loading = false;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();

    if (_isEdit) {
      _namaCtrl.text = widget.existing!.nama;
      _kodeCtrl.text = widget.existing!.kode;
      _deskCtrl.text = widget.existing!.deskripsi ?? '';
      _aktif = widget.existing!.aktif;
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _kodeCtrl.dispose();
    _deskCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = {
        'nama': _namaCtrl.text.trim(),
        'kode': _kodeCtrl.text.trim().toUpperCase(),
        'deskripsi': _deskCtrl.text.trim(),
        'aktif': _aktif,
      };

      if (_isEdit) {
        await ref
            .read(divisiRepositoryProvider)
            .update(widget.existing!.id, data);
      } else {
        await ref.read(divisiRepositoryProvider).create(data);
      }

      ref.invalidate(divisiListProvider);
      ref.invalidate(dashboardProvider);

      if (!mounted) return;
      context.pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = parseFirebaseError(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Divisi' : 'Tambah Divisi'),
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
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.red),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _label('Nama Divisi'),
              TextFormField(
                controller: _namaCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Contoh: Biro Kreatif',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nama wajib diisi';
                  }

                  if (v.trim().length < 3) {
                    return 'Nama minimal 3 karakter';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              _label('Kode Divisi'),
              TextFormField(
                controller: _kodeCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                textCapitalization: TextCapitalization.characters,
                maxLength: 8,
                decoration: const InputDecoration(
                  hintText: 'Contoh: KRTF',
                  counterStyle: TextStyle(color: AppColors.textMuted),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Kode wajib diisi';
                  }

                  if (v.trim().length < 2) {
                    return 'Kode minimal 2 karakter';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              _label('Deskripsi (opsional)'),
              TextFormField(
                controller: _deskCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Deskripsi singkat divisi ini',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Status Aktif',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Switch(
                    value: _aktif,
                    onChanged: _loading
                        ? null
                        : (v) {
                            setState(() {
                              _aktif = v;
                            });
                          },
                    activeColor: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _loading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _save,
                        child: Text(
                          _isEdit ? 'Simpan Perubahan' : 'Tambah Divisi',
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
        ),
      ),
    );
  }
}
