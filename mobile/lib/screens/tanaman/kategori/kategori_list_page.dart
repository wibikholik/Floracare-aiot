import 'package:flutter/material.dart';
import 'package:flutter_application_1/helper/app_colors.dart';
import 'package:flutter_application_1/helper/ui_helper.dart';
import 'package:flutter_application_1/models/kategori_model.dart';
import 'package:flutter_application_1/screens/tanaman/kategori/kategori_form_page.dart';
import 'package:flutter_application_1/services/kategori_service.dart';
import 'package:flutter_application_1/widget/empty_state.dart';
import 'package:flutter_application_1/widget/status_badge.dart';

class KategoriListView extends StatefulWidget {
  final VoidCallback? onDataChanged;

  const KategoriListView({super.key, this.onDataChanged});

  @override
  State<KategoriListView> createState() => KategoriListViewState();
}

class KategoriListViewState extends State<KategoriListView> {
  final _service = KategoriService();
  List<Kategori> _daftarKategori = [];
  bool _isLoading = true;
  String? _pesanError;

  // ───────────────────────── Logika (tidak diubah) ─────────────────────────

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() {
      _isLoading = true;
      _pesanError = null;
    });

    try {
      final data = await _service.getKategori();
      if (!mounted) return;
      setState(() => _daftarKategori = data);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pesanError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _snack(String pesan, {bool isError = false}) {
    if (!mounted) return;
    showAppSnack(context, pesan);
  }

  Future<void> bukaForm({Kategori? kategori}) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => KategoriFormPage(kategori: kategori)),
    );

    if (berhasil == true) {
      await reload();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _hapusKategori(Kategori kategori) async {
    final yakin = await konfirmasiHapus(
      context,
      judul: 'Hapus kategori?',
      pesan:
          'Kategori "${kategori.nama}" akan dihapus. Tanaman di kategori ini tidak ikut terhapus.',
    );
    if (!yakin) return;

    try {
      final pesan = await _service.hapusKategori(kategori.id);
      _snack(pesan);
      await reload();
      widget.onDataChanged?.call();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  // ───────────────────────────── Tampilan ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: reload,
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    final tinggi = MediaQuery.of(context).size.height;

    if (_pesanError != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: tinggi * 0.15),
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: _pesanError!,
            subtitle: 'Tarik ke bawah untuk coba lagi',
          ),
        ],
      );
    }

    if (_daftarKategori.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: tinggi * 0.12),
          const EmptyState(
            icon: Icons.category_rounded,
            title: 'Belum ada kategori',
            subtitle: 'Tekan "Tambah Kategori" untuk mulai',
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: _daftarKategori.length,
      itemBuilder: (context, index) => _kartuKategori(_daftarKategori[index]),
    );
  }

  Widget _kartuKategori(Kategori item) {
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
              color: AppColors.petal.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.category_rounded,
                color: AppColors.petalDeep, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(item.nama,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink)),
                ),
                if (item.deskripsi.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(item.deskripsi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.muted)),
                  ),
                const SizedBox(height: 10),
                StatusBadge('${item.tanamanCount} tanaman'),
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
                bukaForm(kategori: item);
              } else if (aksi == 'hapus') {
                _hapusKategori(item);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'ubah',
                child: Row(children: [
                  Icon(Icons.edit_outlined, size: 18),
                  SizedBox(width: 10),
                  Text('Ubah'),
                ]),
              ),
              PopupMenuItem(
                value: 'hapus',
                child: Row(children: [
                  Icon(Icons.delete_outline_rounded,
                      size: 18, color: AppColors.bahaya),
                  SizedBox(width: 10),
                  Text('Hapus', style: TextStyle(color: AppColors.bahaya)),
                ]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}