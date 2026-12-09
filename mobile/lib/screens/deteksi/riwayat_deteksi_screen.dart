// Simpan di: lib/screens/deteksi/riwayat_deteksi_screen.dart
import 'package:flutter/material.dart';
import '../../helper/app_colors.dart';
import '../../helper/ui_helper.dart';
import '../../models/deteksi_penyakit.dart';
import '../../services/deteksi_penyakit_service.dart';
import 'package:flutter_application_1/widget/deteksi_widgets.dart';
import 'package:flutter_application_1/widget/empty_state.dart';
import 'package:flutter_application_1/widget/status_badge.dart';
import 'detail_deteksi_screen.dart';

enum _Filter { semua, perlu, selesai }

class RiwayatDeteksiScreen extends StatefulWidget {
  /// Opsional. Kosong = semua riwayat milik pengguna.
  final int? tanamanId;
  const RiwayatDeteksiScreen({super.key, this.tanamanId});

  @override
  State<RiwayatDeteksiScreen> createState() => _RiwayatDeteksiScreenState();
}

class _RiwayatDeteksiScreenState extends State<RiwayatDeteksiScreen> {
  final _service = DeteksiPenyakitService();
  List<DeteksiPenyakit>? _data;
  String? _error;
  _Filter _filter = _Filter.semua;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final data = await _service.riwayat(tanamanId: widget.tanamanId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      final pesan =
          e is ApiException ? e.message : 'Tidak dapat terhubung ke server.';
      if (_data == null) {
        setState(() => _error = pesan);
      } else {
        showAppSnack(context, pesan);
      }
    }
  }

  bool _perluDitangani(DeteksiPenyakit d) =>
      !d.sudahDitangani &&
      (d.statusKondisi == 'sakit' || d.statusKondisi == 'terindikasi_hama');

  Future<void> _tandai(DeteksiPenyakit item) async {
    final nilaiBaru = !item.sudahDitangani;
    final catatan = await showCatatanSheet(context,
        selesai: nilaiBaru, catatanAwal: item.catatan);
    if (catatan == null || !mounted) return;

    try {
      await _service.ubahStatus(item.id,
          sudahDitangani: nilaiBaru, catatan: catatan);
      if (!mounted) return;
      showAppSnack(context, 'Status penanganan diperbarui');
      await _muat();
    } on ApiException catch (e) {
      if (mounted) showAppSnack(context, e.message);
    } catch (_) {
      if (mounted) showAppSnack(context, 'Tidak dapat terhubung ke server.');
    }
  }

  Future<void> _bukaDetail(DeteksiPenyakit d) async {
    final adaPerubahan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => DetailDeteksiScreen(deteksi: d)),
    );
    if (adaPerubahan == true && mounted) await _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: appBarDeteksi('Riwayat Deteksi Hama'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _muat,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: _isi(),
        ),
      ),
    );
  }

  List<Widget> _isi() {
    final data = _data;

    if (data == null && _error == null) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 80),
          child: Center(
              child: CircularProgressIndicator(color: AppColors.primary)),
        ),
      ];
    }
    if (data == null) {
      return [
        const SizedBox(height: 60),
        EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Gagal memuat riwayat',
            subtitle: _error),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () {
              setState(() => _error = null);
              _muat();
            },
            child: const Text('Coba lagi'),
          ),
        ),
      ];
    }
    if (data.isEmpty) {
      return const [
        SizedBox(height: 60),
        EmptyState(
            icon: Icons.eco_rounded,
            title: 'Belum ada riwayat deteksi',
            subtitle: 'Hasil pemindaian tanaman akan muncul di sini.'),
      ];
    }

    final tampil = data
        .where((d) => switch (_filter) {
              _Filter.semua => true,
              _Filter.perlu => _perluDitangani(d),
              _Filter.selesai => d.sudahDitangani,
            })
        .toList();

    return [
      _ringkasan(data),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        children: [
          _chip('Semua', _Filter.semua),
          _chip('Perlu ditangani', _Filter.perlu),
          _chip('Sudah ditangani', _Filter.selesai),
        ],
      ),
      const SizedBox(height: 14),
      if (tampil.isEmpty)
        const Padding(
          padding: EdgeInsets.only(top: 32),
          child: EmptyState(
              icon: Icons.filter_alt_off_rounded,
              title: 'Tidak ada data di filter ini'),
        ),
      ...tampil.map(_kartu),
    ];
  }

  Widget _ringkasan(List<DeteksiPenyakit> data) {
    Widget angka(int n, String label, Color warna) => Expanded(
          child: Column(
            children: [
              Text('$n',
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: warna)),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.primarySoft)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          angka(data.length, 'Total scan', Colors.white),
          angka(data.where(_perluDitangani).length, 'Perlu ditangani',
              AppColors.pollen),
          angka(data.where((d) => d.sudahDitangani).length, 'Sudah ditangani',
              AppColors.petal),
        ],
      ),
    );
  }

  Widget _chip(String teks, _Filter nilai) {
    final aktif = _filter == nilai;
    return ChoiceChip(
      label: Text(teks),
      selected: aktif,
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: aktif ? Colors.white : AppColors.muted),
      onSelected: (_) => setState(() => _filter = nilai),
    );
  }

  Widget _kartu(DeteksiPenyakit d) {
    final s = StatusDeteksi.dari(d.statusKondisi);
    final tanaman = d.namaTanamanTerdeteksi ?? '';
    final catatan = d.catatan ?? '';
    final bisaDitandai = d.sudahDitangani || d.statusKondisi != 'sehat';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _bukaDetail(d),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Hero(
                      tag: 'deteksi-${d.id}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                            width: 84,
                            height: 96,
                            child: FotoDeteksi(d.fotoUrl)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatusBadge(s.label, tone: s.tone),
                          const SizedBox(height: 6),
                          Text(d.hasilKlasifikasi,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink)),
                          const SizedBox(height: 4),
                          Text(
                            [
                              if (tanaman.isNotEmpty) tanaman,
                              'Yakin ${d.tingkatKeyakinan.toStringAsFixed(0)}%',
                            ].join(' • '),
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted),
                          ),
                          Text(formatTanggal(d.createdAt),
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (catatan.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: AppColors.field,
                        borderRadius: BorderRadius.circular(12)),
                    child: Text('Catatan: $catatan',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.ink)),
                  ),
                if (bisaDitandai)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _tandai(d),
                      style: TextButton.styleFrom(
                          foregroundColor: d.sudahDitangani
                              ? AppColors.aman
                              : AppColors.primary),
                      icon: Icon(
                          d.sudahDitangani
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18),
                      label: Text(d.sudahDitangani
                          ? 'Sudah ditangani'
                          : 'Tandai ditangani'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}