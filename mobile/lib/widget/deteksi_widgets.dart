// Simpan di: lib/widgets/deteksi_widgets.dart
// Komponen bersama untuk halaman scan, riwayat, dan detail deteksi.
import 'package:flutter/material.dart';
import '../helper/app_colors.dart';
import '../models/deteksi_penyakit.dart';
import 'section_card.dart';
import 'status_badge.dart';

/// Label, warna, dan ikon untuk tiap status kondisi.
class StatusDeteksi {
  final String label;
  final String pesan;
  final IconData icon;
  final StatusTone tone;
  final Color warna;
  final Color latar;

  const StatusDeteksi._(
      this.label, this.pesan, this.icon, this.tone, this.warna, this.latar);

  static StatusDeteksi dari(String status) => switch (status) {
        'sehat' => const StatusDeteksi._(
            'Sehat',
            'Tanaman terlihat baik. Lanjutkan perawatan rutin.',
            Icons.verified_rounded,
            StatusTone.aman,
            AppColors.aman,
            AppColors.amanBg),
        'terindikasi_hama' => const StatusDeteksi._(
            'Terindikasi Hama',
            'Ada tanda hama. Periksa dan tangani segera.',
            Icons.bug_report_rounded,
            StatusTone.waspada,
            AppColors.waspada,
            AppColors.waspadaBg),
        'sakit' => const StatusDeteksi._(
            'Sakit / Penyakit',
            'Tanaman butuh tindakan perawatan.',
            Icons.healing_rounded,
            StatusTone.bahaya,
            AppColors.bahaya,
            AppColors.bahayaBg),
        _ => const StatusDeteksi._(
            'Belum Yakin',
            'Coba foto ulang lebih dekat dan terang.',
            Icons.help_rounded,
            StatusTone.netral,
            AppColors.muted,
            AppColors.field),
      };
}

String formatTanggal(DateTime? dt) {
  if (dt == null) return '-';
  const bulan = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];
  final l = dt.toLocal();
  final jam = l.hour.toString().padLeft(2, '0');
  final menit = l.minute.toString().padLeft(2, '0');
  return '${l.day} ${bulan[l.month - 1]} ${l.year} • $jam:$menit';
}

ButtonStyle gayaTombolUtama([Color warna = AppColors.primary]) =>
    FilledButton.styleFrom(
      backgroundColor: warna,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    );

/// AppBar seragam untuk halaman deteksi.
AppBar appBarDeteksi(String judul, {List<Widget>? actions}) => AppBar(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Text(judul,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      actions: actions,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24))),
    );

/// Foto dari server, lengkap dengan tampilan loading & gagal.
class FotoDeteksi extends StatelessWidget {
  final String url;
  const FotoDeteksi(this.url, {super.key});

  Widget _kosong(IconData icon) => ColoredBox(
        color: AppColors.primarySoft,
        child: Center(child: Icon(icon, color: AppColors.primary, size: 32)),
      );

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _kosong(Icons.image_not_supported_outlined);
    return Image.network(
      url,
      fit: BoxFit.cover,
      loadingBuilder: (_, child, progress) =>
          progress == null ? child : _kosong(Icons.local_florist_outlined),
      errorBuilder: (_, __, ___) => _kosong(Icons.broken_image_outlined),
    );
  }
}

/// Muncul halus dari bawah.
class MunculHalus extends StatelessWidget {
  final Widget child;
  const MunculHalus({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
            offset: Offset(0, 24 * (1 - v)), child: child),
      ),
    );
  }
}

/// Cincin persentase keyakinan AI (beranimasi).
class CincinKeyakinan extends StatelessWidget {
  final double nilai; // 0 - 100
  final Color warna;
  const CincinKeyakinan({super.key, required this.nilai, required this.warna});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: (nilai / 100).clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => SizedBox(
        width: 74,
        height: 74,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: v,
              strokeWidth: 7,
              strokeCap: StrokeCap.round,
              color: warna,
              backgroundColor: AppColors.field,
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${(v * 100).round()}%',
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink)),
                  const Text('yakin',
                      style: TextStyle(fontSize: 10, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pil extends StatelessWidget {
  final IconData icon;
  final String teks;
  const _Pil(this.icon, this.teks);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: AppColors.field, borderRadius: BorderRadius.circular(99)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(teks,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink)),
            ),
          ],
        ),
      );
}

/// Kartu hasil analisis. Dipakai di halaman scan dan detail.
class KartuVonis extends StatelessWidget {
  final DeteksiPenyakit data;
  const KartuVonis({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final s = StatusDeteksi.dari(data.statusKondisi);
    final tanaman = data.namaTanamanTerdeteksi ?? '';
    final masalah = (data.jenisMasalah ?? '').replaceAll('_', ' ');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Container(
            color: s.latar,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white,
                  child: Icon(s.icon, color: s.warna),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.label,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: s.warna)),
                      Text(s.pesan,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.ink)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(data.hasilKlasifikasi,
                          style: const TextStyle(
                              fontSize: 21,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink)),
                    ),
                    const SizedBox(width: 12),
                    CincinKeyakinan(
                        nilai: data.tingkatKeyakinan, warna: s.warna),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (tanaman.isNotEmpty) _Pil(Icons.eco_rounded, tanaman),
                    if (masalah.isNotEmpty)
                      _Pil(Icons.category_rounded, masalah),
                    _Pil(
                      data.dariEsp32
                          ? Icons.videocam_rounded
                          : Icons.smartphone_rounded,
                      data.dariEsp32 ? 'Otomatis ESP32-CAM' : 'Kamera HP',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Saran penanganan. Baris bernomor/berpoin ditampilkan sebagai langkah.
class KartuSaran extends StatelessWidget {
  final String? teks;
  const KartuSaran({super.key, this.teks});

  static final _nomor = RegExp(r'^(\d{1,2})[.)]\s+(.*)$');
  static final _poin = RegExp(r'^[-•*]\s+(.*)$');

  Widget _baris(String mentah) {
    final baris =
        mentah.replaceAll('**', '').replaceFirst(RegExp(r'^#+\s*'), '').trim();
    final n = _nomor.firstMatch(baris);
    final p = _poin.firstMatch(baris);
    final isi = n?.group(2) ?? p?.group(1) ?? baris;
    final teksIsi = Text(isi,
        style:
            const TextStyle(fontSize: 14, height: 1.55, color: AppColors.ink));

    if (n == null && p == null) {
      return Padding(
          padding: const EdgeInsets.only(bottom: 10), child: teksIsi);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: AppColors.primarySoft, shape: BoxShape.circle),
            child: n != null
                ? Text(n.group(1)!,
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary))
                : const Icon(Icons.eco_rounded,
                    size: 13, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(child: teksIsi),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daftar =
        (teks ?? '').split('\n').where((b) => b.trim().isNotEmpty).toList();
    return SectionCard(
      icon: Icons.medical_services_rounded,
      title: 'Saran Penanganan & Dosis Obat',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: daftar.isEmpty
            ? [_baris('Tidak ada saran penanganan khusus.')]
            : daftar.map(_baris).toList(),
      ),
    );
  }
}

class CatatanAI extends StatelessWidget {
  final String? provider;
  const CatatanAI({super.key, this.provider});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'Hasil ini bantuan AI (${provider ?? 'Gemini'}) dan bukan diagnosis pasti. '
          'Konsultasikan ke pengelola toko jika kondisi parah.',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 11, height: 1.5, color: AppColors.muted),
        ),
      );
}

/// Bottom sheet catatan tindakan. Hasil null = dibatalkan.
Future<String?> showCatatanSheet(
  BuildContext context, {
  required bool selesai,
  String? catatanAwal,
}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) =>
          _SheetCatatan(selesai: selesai, catatanAwal: catatanAwal ?? ''),
    );

class _SheetCatatan extends StatefulWidget {
  final bool selesai;
  final String catatanAwal;
  const _SheetCatatan({required this.selesai, required this.catatanAwal});

  @override
  State<_SheetCatatan> createState() => _SheetCatatanState();
}

class _SheetCatatanState extends State<_SheetCatatan> {
  late final _ctrl = TextEditingController(text: widget.catatanAwal);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.selesai
                  ? 'Tandai Sudah Ditangani'
                  : 'Batalkan Status Ditangani',
              style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink),
            ),
            const SizedBox(height: 4),
            const Text('Catatan tindakan (opsional)',
                style: TextStyle(fontSize: 13, color: AppColors.muted)),
            const SizedBox(height: 14),
            TextField(
              controller: _ctrl,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText:
                    'Misal: Daun sakit sudah dipangkas & disemprot fungisida',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: gayaTombolUtama(),
              onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
              child: const Text('Simpan'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal',
                  style: TextStyle(color: AppColors.muted)),
            ),
          ],
        ),
      ),
    );
  }
}
