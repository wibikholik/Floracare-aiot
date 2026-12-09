// Simpan di: lib/screens/deteksi/scan_deteksi_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../helper/app_colors.dart';
import '../../models/deteksi_penyakit.dart';
import '../../services/deteksi_penyakit_service.dart';
import 'package:flutter_application_1/widget/deteksi_widgets.dart';
import 'riwayat_deteksi_screen.dart';

class ScanDeteksiScreen extends StatefulWidget {
  final int? tanamanId;
  final String? namaTanaman;
  final DeteksiPenyakit? temuanAwal;

  const ScanDeteksiScreen({
    super.key,
    this.tanamanId,
    this.namaTanaman,
    this.temuanAwal,
  });

  @override
  State<ScanDeteksiScreen> createState() => _ScanDeteksiScreenState();
}

class _ScanDeteksiScreenState extends State<ScanDeteksiScreen>
    with SingleTickerProviderStateMixin {
  final _picker = ImagePicker();
  final _service = DeteksiPenyakitService();
  final _kunciHasil = GlobalKey();

  // Garis pemindai, hanya berjalan saat AI menganalisis.
  late final AnimationController _pindai = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  File? _foto;
  DeteksiPenyakit? _hasil;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _hasil = widget.temuanAwal;
  }

  @override
  void dispose() {
    _pindai.dispose();
    super.dispose();
  }

  Future<void> _ambilFoto(ImageSource sumber) async {
    final x = await _picker.pickImage(
      source: sumber,
      imageQuality: 80,
      maxWidth: 1280,
    );
    if (x == null || !mounted) return;
    setState(() {
      _foto = File(x.path);
      _hasil = null;
      _error = null;
    });
  }

  Future<void> _analisis() async {
    if (_foto == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    _pindai.repeat(reverse: true);
    try {
      final hasil = await _service.analisis(
        tanamanId: widget.tanamanId,
        foto: _foto!,
      );
      if (!mounted) return;
      setState(() => _hasil = hasil);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _kunciHasil.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic);
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Tidak dapat terhubung ke server.');
    } finally {
      if (mounted) {
        _pindai
          ..stop()
          ..reset();
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final adaGambar = _foto != null || (_hasil?.fotoUrl.isNotEmpty ?? false);

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: appBarDeteksi(
        widget.namaTanaman != null
            ? 'Deteksi: ${widget.namaTanaman}'
            : 'Deteksi Hama & Penyakit',
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: widget.tanamanId != null
                ? 'Riwayat Tanaman Ini'
                : 'Riwayat Deteksi',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    RiwayatDeteksiScreen(tanamanId: widget.tanamanId),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bingkaiKamera(adaGambar),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _pilihanSumber(
                    Icons.photo_camera_rounded,
                    _hasil?.dariEsp32 == true ? 'Verifikasi' : 'Kamera',
                    _hasil?.dariEsp32 == true
                        ? 'Pakai kamera HP'
                        : 'Ambil foto baru',
                    ImageSource.camera,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _pilihanSumber(Icons.photo_library_rounded, 'Galeri',
                      'Pilih dari HP', ImageSource.gallery),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: gayaTombolUtama().copyWith(
                backgroundColor: WidgetStateProperty.resolveWith((s) =>
                    s.contains(WidgetState.disabled)
                        ? (_loading ? AppColors.primaryDark : AppColors.field)
                        : AppColors.primary),
                foregroundColor: WidgetStateProperty.resolveWith((s) =>
                    s.contains(WidgetState.disabled) && !_loading
                        ? AppColors.muted
                        : Colors.white),
              ),
              onPressed: (_foto == null || _loading) ? null : _analisis,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.auto_awesome_rounded),
              label: Text(_loading ? 'Menganalisis AI...' : 'Analisis Tanaman'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              _kotakError(),
            ],
            const SizedBox(height: 16),
            if (_hasil != null)
              MunculHalus(
                key: ValueKey(_hasil!.id),
                child: Column(
                  key: _kunciHasil,
                  children: [
                    KartuVonis(data: _hasil!),
                    KartuSaran(teks: _hasil!.saranPenanganan),
                    CatatanAI(provider: _hasil!.provider),
                  ],
                ),
              )
            else if (!_loading)
              _tips(),
          ],
        ),
      ),
    );
  }

  Widget _bingkaiKamera(bool adaGambar) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_foto != null)
              Image.file(_foto!, fit: BoxFit.cover)
            else if (adaGambar)
              FotoDeteksi(_hasil!.fotoUrl)
            else
              InkWell(
                onTap: () => _ambilFoto(ImageSource.camera),
                child: const ColoredBox(
                  color: AppColors.primaryDark,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: AppColors.primaryLeaf,
                        child: Icon(Icons.local_florist_rounded,
                            size: 34, color: AppColors.petal),
                      ),
                      SizedBox(height: 14),
                      Text('Arahkan ke daun atau bunga',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800)),
                      SizedBox(height: 4),
                      Text('Ketuk untuk mulai memotret',
                          style: TextStyle(
                              color: AppColors.primarySoft, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            IgnorePointer(
              child: CustomPaint(painter: _SudutPainter()),
            ),
            if (_loading) ...[
              const ColoredBox(color: Color(0x4D1D2620)),
              AnimatedBuilder(
                animation: _pindai,
                builder: (_, child) => Align(
                    alignment: Alignment(0, _pindai.value * 2 - 1),
                    child: child),
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: const BoxDecoration(
                    color: AppColors.pollen,
                    boxShadow: [
                      BoxShadow(
                          color: AppColors.pollen,
                          blurRadius: 18,
                          spreadRadius: 3),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _pilihanSumber(
      IconData icon, String judul, String ket, ImageSource sumber) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _loading ? null : () => _ambilFoto(sumber),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: AppColors.primarySoft,
                child: Icon(icon, size: 19, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: AppColors.ink)),
                    Text(ket,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kotakError() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: AppColors.bahayaBg,
            borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.bahaya),
            const SizedBox(width: 10),
            Expanded(
              child: Text(_error!,
                  style: const TextStyle(color: AppColors.bahaya)),
            ),
          ],
        ),
      );

  Widget _tips() {
    Widget tip(IconData icon, String teks) => Expanded(
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(height: 6),
              Text(teks,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.muted)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.field, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          const Text('Agar hasil akurat',
              style: TextStyle(
                  fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tip(Icons.wb_sunny_rounded, 'Cahaya cukup'),
              tip(Icons.center_focus_strong_rounded, 'Dekat & fokus'),
              tip(Icons.eco_rounded, 'Bagian bergejala'),
            ],
          ),
        ],
      ),
    );
  }
}

/// Sudut bingkai seperti jendela bidik kamera.
class _SudutPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const m = 16.0, p = 28.0;
    final cat = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    void sudut(double x, double y, double dx, double dy) => canvas.drawPath(
          Path()
            ..moveTo(x, y + dy * p)
            ..lineTo(x, y)
            ..lineTo(x + dx * p, y),
          cat,
        );

    sudut(m, m, 1, 1);
    sudut(size.width - m, m, -1, 1);
    sudut(m, size.height - m, 1, -1);
    sudut(size.width - m, size.height - m, -1, -1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}