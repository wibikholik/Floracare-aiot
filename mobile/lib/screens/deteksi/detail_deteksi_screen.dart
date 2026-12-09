// Simpan di: lib/screens/deteksi/detail_deteksi_screen.dart
import 'package:flutter/material.dart';
import '../../helper/app_colors.dart';
import '../../helper/ui_helper.dart';
import '../../models/deteksi_penyakit.dart';
import '../../services/deteksi_penyakit_service.dart';
import 'package:flutter_application_1/widget/deteksi_widgets.dart';
import 'package:flutter_application_1/widget/section_card.dart';

class DetailDeteksiScreen extends StatefulWidget {
  final DeteksiPenyakit deteksi;

  const DetailDeteksiScreen({super.key, required this.deteksi});

  @override
  State<DetailDeteksiScreen> createState() => _DetailDeteksiScreenState();
}

class _DetailDeteksiScreenState extends State<DetailDeteksiScreen> {
  final _service = DeteksiPenyakitService();
  late DeteksiPenyakit _data;
  bool _sedangMenyimpan = false;
  bool _adaPerubahan = false;

  @override
  void initState() {
    super.initState();
    _data = widget.deteksi;
  }

  Future<void> _ubahStatusPenanganan(bool nilaiBaru) async {
    final catatanBaru = await showCatatanSheet(context,
        selesai: nilaiBaru, catatanAwal: _data.catatan);
    if (catatanBaru == null || !mounted) return;

    setState(() => _sedangMenyimpan = true);
    try {
      await _service.ubahStatus(
        _data.id,
        sudahDitangani: nilaiBaru,
        catatan: catatanBaru,
      );
      if (!mounted) return;
      setState(() {
        _data = DeteksiPenyakit(
          id: _data.id,
          tanamanId: _data.tanamanId,
          namaTanamanTerdeteksi: _data.namaTanamanTerdeteksi,
          fotoUrl: _data.fotoUrl,
          hasilKlasifikasi: _data.hasilKlasifikasi,
          jenisMasalah: _data.jenisMasalah,
          tingkatKeyakinan: _data.tingkatKeyakinan,
          statusKondisi: _data.statusKondisi,
          saranPenanganan: _data.saranPenanganan,
          sudahDitangani: nilaiBaru,
          catatan: catatanBaru,
          provider: _data.provider,
          createdAt: _data.createdAt,
        );
        _adaPerubahan = true;
      });
      showAppSnack(context, 'Status penanganan diperbarui');
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message);
    } catch (_) {
      if (mounted) showAppSnack(context, 'Tidak dapat terhubung ke server.');
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  Future<void> _hapusRiwayat() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cream,
        icon: const Icon(Icons.delete_forever_rounded,
            color: AppColors.bahaya, size: 36),
        title: const Text('Hapus Riwayat Deteksi'),
        content: const Text('Riwayat analisis ini akan dihapus permanen?',
            textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                const Text('Batal', style: TextStyle(color: AppColors.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bahaya),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    setState(() => _sedangMenyimpan = true);
    try {
      await _service.hapus(_data.id);
      if (!mounted) return;
      showAppSnack(context, 'Riwayat deteksi dihapus');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sedangMenyimpan = false);
      showAppSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _sedangMenyimpan = false);
      showAppSnack(context, 'Tidak dapat terhubung ke server.');
    }
  }

  void _perbesarFoto() {
    Navigator.push(
      context,
      fadeRoute(
        Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
              backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: Center(
            child: InteractiveViewer(
              maxScale: 5,
              child: Image.network(
                _data.fotoUrl,
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image,
                    color: Colors.white, size: 48),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pop(context, _adaPerubahan);
      },
      child: Scaffold(
        backgroundColor: AppColors.cream,
        bottomNavigationBar: _tombolBawah(),
        body: CustomScrollView(
          slivers: [
            _headerFoto(),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              sliver: SliverToBoxAdapter(
                child: MunculHalus(
                  child: Column(
                    children: [
                      KartuVonis(data: _data),
                      KartuSaran(teks: _data.saranPenanganan),
                      _kartuPenanganan(),
                      CatatanAI(provider: _data.provider),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerFoto() {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 300,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      title: const Text('Detail Analisis AI',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      actions: [
        IconButton(
          icon: const Icon(Icons.delete_outline_rounded),
          tooltip: 'Hapus Riwayat',
          onPressed: _sedangMenyimpan ? null : _hapusRiwayat,
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: GestureDetector(
          onTap: _data.fotoUrl.isEmpty ? null : _perbesarFoto,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                  tag: 'deteksi-${_data.id}',
                  child: FotoDeteksi(_data.fotoUrl)),
              // Gradasi agar judul tetap terbaca
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xB31D2620),
                      Colors.transparent,
                      Color(0x991D2620),
                    ],
                    stops: [0, 0.45, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 15, color: Colors.white),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(formatTanggal(_data.createdAt),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                    if (_data.fotoUrl.isNotEmpty)
                      const Icon(Icons.zoom_out_map_rounded,
                          size: 18, color: Colors.white),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kartuPenanganan() {
    final selesai = _data.sudahDitangani;
    final catatan = _data.catatan ?? '';

    Widget langkah(String judul, String ket, bool aktif) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
                aktif
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: aktif ? AppColors.aman : AppColors.muted,
                size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: AppColors.ink)),
                  Text(ket,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        );

    return SectionCard(
      icon: Icons.task_alt_rounded,
      title: 'Status Penanganan',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          langkah('Terdeteksi', formatTanggal(_data.createdAt), true),
          Container(
            width: 2,
            height: 18,
            margin: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
            color: selesai ? AppColors.aman : AppColors.field,
          ),
          langkah(
            'Sudah ditangani',
            selesai
                ? 'Tanaman sudah diberi tindakan perawatan'
                : 'Menunggu tindakan perawatan',
            selesai,
          ),
          if (catatan.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(14)),
              child: Text('Catatan tindakan:\n$catatan',
                  style: const TextStyle(
                      fontSize: 13, height: 1.5, color: AppColors.ink)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tombolBawah() {
    final selesai = _data.sudahDitangani;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          style: selesai
              ? gayaTombolUtama(AppColors.field).copyWith(
                  foregroundColor:
                      const WidgetStatePropertyAll(AppColors.ink))
              : gayaTombolUtama(),
          onPressed: _sedangMenyimpan
              ? null
              : () => _ubahStatusPenanganan(!selesai),
          icon: _sedangMenyimpan
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Icon(selesai ? Icons.undo_rounded : Icons.task_alt_rounded),
          label:
              Text(selesai ? 'Batalkan Status Ditangani' : 'Tandai Sudah Ditangani'),
        ),
      ),
    );
  }
}