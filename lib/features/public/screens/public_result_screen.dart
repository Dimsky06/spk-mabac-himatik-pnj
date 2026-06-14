// lib/features/public/screens/public_result_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/app_logo.dart';
import '../data/repositories/public_result_repository.dart';

const Color _gold = Color(0xFFF59E0B);
const Color _purpleSoft = Color(0xFFA78BFA);

class PublicResultScreen extends ConsumerWidget {
  const PublicResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final publicAsync = ref.watch(publicResultProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: publicAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _PublicErrorView(
            message: e.toString(),
            onRetry: () => ref.invalidate(publicResultProvider),
          ),
          data: (data) {
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(publicResultProvider);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _PublicHeader(periode: data.periode),
                  const SizedBox(height: 28),
                  _HeroSection(data: data),
                  const SizedBox(height: 18),
                  _SummaryGrid(data: data),
                  const SizedBox(height: 24),
                  _OverallBestCard(
                    row: data.overallBest,
                    periode: data.periode,
                  ),
                  const SizedBox(height: 26),
                  _SectionTitle(
                    title: 'Perankingan Per Divisi',
                    subtitle:
                        'Staff terbaik tiap divisi berdasarkan metode MABAC periode ${data.periode}.',
                    icon: Icons.account_balance_rounded,
                  ),
                  const SizedBox(height: 12),
                  ...data.divisiRankings.map(
                    (divisi) => _DivisiRankingCard(divisi: divisi),
                  ),
                  const SizedBox(height: 24),
                  _MabacInfoCard(kriteria: data.kriteria),
                  const SizedBox(height: 28),
                  const _PublicFooter(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PublicHeader extends StatelessWidget {
  final String periode;

  const _PublicHeader({
    required this.periode,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const AppLogo(size: 36),
        const SizedBox(width: 10),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            children: [
              TextSpan(
                text: 'HIMATIK',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              TextSpan(
                text: 'SPK',
                style: TextStyle(color: AppColors.primary),
              ),
            ],
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.35),
            ),
          ),
          child: Text(
            periode,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () => context.go('/login'),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.settings,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 4),
                Text(
                  'Admin',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroSection extends StatelessWidget {
  final PublicResultData data;

  const _HeroSection({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.35),
            ),
          ),
          child: const Text(
            '⭐ Hasil Resmi · Metode MABAC',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ),
        const SizedBox(height: 18),
        RichText(
          textAlign: TextAlign.center,
          text: const TextSpan(
            style: TextStyle(
              fontSize: 32,
              height: 1.15,
              fontWeight: FontWeight.w900,
            ),
            children: [
              TextSpan(
                text: 'Staff Terbaik ',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              TextSpan(
                text: 'HIMATIK',
                style: TextStyle(color: _gold),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Pemilihan berbasis Sistem Pendukung Keputusan metode MABAC dengan 10 kriteria penilaian terbobot.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _MiniInfo(text: '📅 Periode: ${data.periode}'),
            _MiniInfo(text: '🏛️ ${data.totalDivisi} Divisi'),
            _MiniInfo(text: '👥 ${data.totalStaffDinilai} Staff'),
            _MiniInfo(text: '📋 ${data.totalKriteria} Kriteria'),
          ],
        ),
      ],
    );
  }
}

class _MiniInfo extends StatelessWidget {
  final String text;

  const _MiniInfo({
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final PublicResultData data;

  const _SummaryGrid({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.85,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      children: [
        _SummaryCard(
          value: '${data.totalDivisi}',
          label: 'Divisi',
          color: AppColors.primary,
        ),
        _SummaryCard(
          value: '${data.totalStaffDinilai}',
          label: 'Staff Dinilai',
          color: AppColors.green,
        ),
        _SummaryCard(
          value: '${data.totalKriteria}',
          label: 'Kriteria',
          color: _purpleSoft,
        ),
        _SummaryCard(
          value: '${data.totalPeriodeData}',
          label: 'Periode Data',
          color: _gold,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _SummaryCard({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverallBestCard extends StatelessWidget {
  final PublicRankingRow? row;
  final String periode;

  const _OverallBestCard({
    required this.row,
    required this.periode,
  });

  @override
  Widget build(BuildContext context) {
    final best = row;

    if (best == null) {
      return const _EmptyPublicCard(
        title: 'Belum ada staff terbaik',
        subtitle: 'Data ranking belum tersedia.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: 'Staff Terbaik Keseluruhan',
          subtitle:
              'Nilai Si MABAC tertinggi dari seluruh divisi pada periode $periode.',
          icon: Icons.star_rounded,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _gold.withOpacity(0.16),
                AppColors.surface,
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold.withOpacity(0.45)),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _gold,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  best.initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🏛️ ${best.divisi}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      best.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${best.nim} · ${best.jabatan}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Nilai Si MABAC',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatScore(best.nilai, withSign: true),
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '🥇 #1',
                    style: TextStyle(
                      color: _gold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DivisiRankingCard extends StatelessWidget {
  final PublicDivisiRanking divisi;

  const _DivisiRankingCard({
    required this.divisi,
  });

  @override
  Widget build(BuildContext context) {
    final best = divisi.best;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withOpacity(0.35),
                    ),
                  ),
                  child: Text(
                    divisi.kode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        divisi.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${divisi.totalStaff} staff',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                if (best != null)
                  Container(
                    constraints: const BoxConstraints(maxWidth: 130),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _gold.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _gold.withOpacity(0.35),
                      ),
                    ),
                    child: Text(
                      '⭐ ${best.nama}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          ...divisi.rows.map((row) => _RankingRowTile(row: row)),
        ],
      ),
    );
  }
}

class _RankingRowTile extends StatelessWidget {
  final PublicRankingRow row;

  const _RankingRowTile({
    required this.row,
  });

  @override
  Widget build(BuildContext context) {
    final isTopThree = row.peringkat >= 1 && row.peringkat <= 3;

    final rankLabel = row.peringkat == 1
        ? '🥇'
        : row.peringkat == 2
            ? '🥈'
            : row.peringkat == 3
                ? '🥉'
                : '#${row.peringkat}';

    final valueColor = row.nilai >= 0 ? AppColors.green : AppColors.red;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isTopThree
                  ? _gold.withOpacity(0.13)
                  : AppColors.bg.withOpacity(0.8),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              rankLabel,
              style: TextStyle(
                color: isTopThree ? _gold : AppColors.textSecondary,
                fontSize: isTopThree ? 15 : 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isTopThree ? _gold : AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  row.jabatan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _formatScore(row.nilai, withSign: true),
            style: TextStyle(
              color: valueColor,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _MabacInfoCard extends StatelessWidget {
  final List<PublicKriteriaItem> kriteria;

  const _MabacInfoCard({
    required this.kriteria,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(
            title: 'Tentang Metode MABAC',
            subtitle:
                'MABAC membandingkan setiap alternatif staff terhadap batas area aproksimasi atau BAA.',
            icon: Icons.architecture_rounded,
          ),
          const SizedBox(height: 14),
          const Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _StepChip(
                no: '1',
                title: 'Matriks X',
                subtitle: 'Nilai asli 1–5',
              ),
              _StepChip(
                no: '2',
                title: 'Normalisasi',
                subtitle: 'Skala 0–1',
              ),
              _StepChip(
                no: '3',
                title: 'Bobot V',
                subtitle: 'Nilai × bobot',
              ),
              _StepChip(
                no: '4',
                title: 'Batas G',
                subtitle: 'Area pembanding',
              ),
              _StepChip(
                no: '5',
                title: 'Jarak Q',
                subtitle: 'Selisih dari batas',
              ),
              _StepChip(
                no: '6',
                title: 'Nilai Si',
                subtitle: 'Total jarak',
              ),
              _StepChip(
                no: '7',
                title: 'Ranking',
                subtitle: 'Si terbesar #1',
              ),
            ],
          ),
          if (kriteria.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text(
              '10 Kriteria Penilaian',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            ...kriteria.map(
              (k) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Text(
                      k.kode,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        k.nama,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Text(
                      '↑',
                      style: TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepChip extends StatelessWidget {
  final String no;
  final String title;
  final String subtitle;

  const _StepChip({
    required this.no,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 145,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bg.withOpacity(0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              no,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _gold, size: 19),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyPublicCard extends StatelessWidget {
  final String title;
  final String subtitle;

  const _EmptyPublicCard({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.textSecondary,
            size: 36,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _PublicErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _PublicErrorView({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.red,
              size: 52,
            ),
            const SizedBox(height: 12),
            const Text(
              'Gagal memuat halaman publik',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PublicFooter extends StatelessWidget {
  const _PublicFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppLogo(size: 42),
        const SizedBox(height: 10),
        const Text(
          'HIMATIK SPK',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Sistem Pendukung Keputusan Pemilihan Staff Terbaik\nHimpunan Mahasiswa Teknik Informatika dan Komputer © 2026',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => context.go('/login'),
          child: const Text('Admin Login'),
        ),
      ],
    );
  }
}

String _formatScore(double value, {bool withSign = false}) {
  final formatted = value.toStringAsFixed(4);

  if (!withSign) {
    return formatted;
  }

  return value >= 0 ? '+$formatted' : formatted;
}
