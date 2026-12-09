import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/helper/app_colors.dart';
import 'package:flutter_application_1/helper/ui_helper.dart';
import 'package:flutter_application_1/models/tanaman_model.dart';
import 'package:flutter_application_1/models/zona_model.dart';
import 'package:flutter_application_1/screens/tanaman/kategori/kategori_list_page.dart';
import 'package:flutter_application_1/screens/tanaman/tanaman_form_page.dart';
import 'package:flutter_application_1/screens/tanaman/sampel_sensor_list_page.dart';
import 'package:flutter_application_1/screens/tanaman/zona/zona_list_page.dart';
import 'package:flutter_application_1/services/tanaman_service.dart';
import 'package:flutter_application_1/services/zona_service.dart';
import 'package:flutter_application_1/widget/status_badge.dart';

class TanamanListPage extends StatefulWidget {
  final int? initialZonaId;

  const TanamanListPage({super.key, this.initialZonaId});

  @override
  State<TanamanListPage> createState() => _TanamanListPageState();
}

class _TanamanListPageState extends State<TanamanListPage>
    with SingleTickerProviderStateMixin {
  final _tanamanService = TanamanService();
  final _zonaService = ZonaService();

  late final TabController _tabController;
  final _zonaKey = GlobalKey<ZonaListViewState>();
  final _kategoriKey = GlobalKey<KategoriListViewState>();

  List<Tanaman> _daftarTanaman = [];
  List<Zona> _daftarZona = [];
  int? _filterZonaId;

  bool _isLoading = true;
  String? _pesanError;

  // ───────────────────────── Logika (tidak diubah) ─────────────────────────

  @override
  void initState() {
    super.initState();
    _filterZonaId = widget.initialZonaId;
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _muatAwal();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _muatAwal() async {
    await _ambilDaftarZona();
    await _ambilTanaman();
  }

  Future<void> _ambilDaftarZona() async {
    try {
      final zonas = await _zonaService.getZona();
      if (!mounted) return;
      setState(() {
        _daftarZona = zonas;
        if (_filterZonaId != null &&
            !_daftarZona.any((z) => z.id == _filterZonaId)) {
          _filterZonaId = null;
        }
      });
    } catch (_) {}
  }

  void _snack(String pesan, {bool isError = false}) {
    if (!mounted) return;
    showAppSnack(context, pesan);
  }

  Future<void> _ambilTanaman() async {
    setState(() {
      _isLoading = true;
      _pesanError = null;
    });

    try {
      final data = await _tanamanService.getTanaman(zonaId: _filterZonaId);
      if (!mounted) return;
      setState(() {
        _daftarTanaman = data;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _bukaFormTanaman({Tanaman? tanaman}) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TanamanFormPage(
          tanaman: tanaman,
          defaultZonaId: _filterZonaId,
        ),
      ),
    );

    if (berhasil == true) {
      await _ambilTanaman();
      _zonaKey.currentState?.reload();
      _kategoriKey.currentState?.reload();
    }
  }

  Future<void> _hapusTanaman(Tanaman tanaman) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus tanaman?'),
        content: Text('"${tanaman.nama}" akan dihapus dan tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bahaya),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin != true) return;

    try {
      final pesan = await _tanamanService.hapusTanaman(tanaman.id);
      _snack(pesan);
      await _ambilTanaman();
      _zonaKey.currentState?.reload();
      _kategoriKey.currentState?.reload();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  void _aksiTombolTambah() {
    if (_tabController.index == 0) {
      _bukaFormTanaman();
    } else if (_tabController.index == 1) {
      _zonaKey.currentState?.bukaForm();
    } else {
      _kategoriKey.currentState?.bukaForm();
    }
  }

  String get _labelTombolTambah {
    if (_tabController.index == 1) return 'Tambah Zona';
    if (_tabController.index == 2) return 'Tambah Kategori';
    return 'Tambah Tanaman';
  }

  // ───────────────────────────── Tampilan ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onPressed: _aksiTombolTambah,
          icon: const Icon(Icons.add_rounded),
          label: Text(_labelTombolTambah,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
        body: Column(
          children: [
            _header(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Daftar Tanaman
                  Column(
                    children: [
                      if (_daftarZona.isNotEmpty) _barFilterZona(),
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: _muatAwal,
                          child: _buildTabTanaman(),
                        ),
                      ),
                    ],
                  ),
                  // Tab 2: Kelola Zona
                  ZonaListView(
                    key: _zonaKey,
                    onDataChanged: () async {
                      await _ambilDaftarZona();
                      await _ambilTanaman();
                    },
                    onPilihZona: (zonaId) {
                      setState(() => _filterZonaId = zonaId);
                      _tabController.animateTo(0);
                      _ambilTanaman();
                    },
                  ),
                  // Tab 3: Kelola Kategori
                  KategoriListView(
                    key: _kategoriKey,
                    onDataChanged: _ambilTanaman,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Header hijau: kembali, judul, refresh, dan tab berbentuk pil
  Widget _header() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            top: -14,
            right: -24,
            child: Transform.rotate(
              angle: 0.5,
              child: Icon(Icons.eco,
                  size: 130, color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali',
                        icon: const Icon(Icons.arrow_back_rounded,
                            color: Colors.white),
                        onPressed: () => Navigator.maybePop(context),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Perbarui semua',
                        icon: const Icon(Icons.refresh_rounded,
                            color: Colors.white),
                        onPressed: () {
                          _muatAwal();
                          _zonaKey.currentState?.reload();
                          _kategoriKey.currentState?.reload();
                        },
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 8, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Manajemen Tanaman',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(
                          _isLoading
                              ? 'Memuat data…'
                              : '${_daftarTanaman.length} tanaman'
                                  '${_filterZonaId == null ? '' : ' di zona ini'}'
                                  ' · ${_daftarZona.length} zona',
                          style: const TextStyle(
                              color: AppColors.primarySoft, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: _segmen(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmen() {
    const item = [
      (Icons.eco_rounded, 'Tanaman'),
      (Icons.grid_view_rounded, 'Zona'),
      (Icons.category_rounded, 'Kategori'),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: List.generate(item.length, (i) {
          final aktif = _tabController.index == i;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _tabController.animateTo(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: aktif ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item[i].$1,
                        size: 16,
                        color: aktif ? AppColors.primary : Colors.white),
                    const SizedBox(width: 6),
                    Text(item[i].$2,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                          color: aktif ? AppColors.primary : Colors.white,
                        )),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // Filter zona berbentuk pil
  Widget _barFilterZona() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        children: [
          _pilFilter('Semua zona', _filterZonaId == null, () {
            setState(() => _filterZonaId = null);
            _ambilTanaman();
          }),
          ..._daftarZona.map((z) => _pilFilter(z.nama, _filterZonaId == z.id, () {
                setState(() => _filterZonaId = z.id);
                _ambilTanaman();
              })),
        ],
      ),
    );
  }

  Widget _pilFilter(String label, bool aktif, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: aktif ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
                color: aktif ? AppColors.primary : AppColors.field, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (aktif) ...[
                const Icon(Icons.check_rounded, size: 15, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: aktif ? Colors.white : AppColors.ink,
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabTanaman() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_pesanError != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.15),
          _pesanKosong(
            Icons.cloud_off_rounded,
            _pesanError!,
            'Tarik ke bawah untuk coba lagi',
          ),
        ],
      );
    }

    if (_daftarTanaman.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: MediaQuery.of(context).size.height * 0.12),
          _pesanKosong(
            Icons.local_florist_outlined,
            _filterZonaId == null
                ? 'Belum ada tanaman'
                : 'Belum ada tanaman di zona ini',
            'Tekan tombol "Tambah Tanaman" untuk mulai',
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: _daftarTanaman.length,
      itemBuilder: (context, index) => _kartuTanaman(_daftarTanaman[index]),
    );
  }

  Widget _pesanKosong(IconData icon, String judul, String keterangan) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
                color: AppColors.primarySoft, shape: BoxShape.circle),
            child: Icon(icon, size: 44, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.ink)),
          const SizedBox(height: 4),
          Text(keterangan,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _kartuTanaman(Tanaman t) {
    final statusLower = t.status.toLowerCase();
    final tone = statusLower == 'sehat'
        ? StatusTone.aman
        : (statusLower.contains('hama') ? StatusTone.bahaya : StatusTone.waspada);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.local_florist_rounded,
                color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(t.nama,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink)),
                ),
                if (t.jenis.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(t.jenis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted)),
                  ),
                if (t.lokasi.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.place_outlined,
                            size: 14, color: AppColors.muted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(t.lokasi,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.muted)),
                        ),
                      ],
                    ),
                  ),
                if (t.catatan.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.field,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(t.catatan,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.ink, height: 1.3)),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    StatusBadge(t.status, tone: tone),
                    if (t.zona != null)
                      StatusBadge(t.zona!.nama, tone: StatusTone.info),
                    if (t.kategori != null) StatusBadge(t.kategori!.nama),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            color: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.muted),
            onSelected: (aksi) {
              if (aksi == 'ubah') {
                _bukaFormTanaman(tanaman: t);
              } else if (aksi == 'sampel') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SampelSensorListPage(tanaman: t)),
                );
              } else if (aksi == 'hapus') {
                _hapusTanaman(t);
              }
            },
            itemBuilder: (context) => [
              _menuItem('ubah', Icons.edit_outlined, 'Ubah'),
              _menuItem('sampel', Icons.sensors_rounded, 'Kelola sampel sensor'),
              _menuItem('hapus', Icons.delete_outline_rounded, 'Hapus',
                  warna: AppColors.bahaya),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(String nilai, IconData icon, String teks,
      {Color warna = AppColors.ink}) {
    return PopupMenuItem(
      value: nilai,
      child: Row(
        children: [
          Icon(icon, size: 18, color: warna),
          const SizedBox(width: 10),
          Text(teks, style: TextStyle(color: warna)),
        ],
      ),
    );
  }
}