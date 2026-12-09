import 'package:flutter/material.dart';
import 'package:flutter_application_1/helper/app_colors.dart';
import 'package:flutter_application_1/helper/ui_helper.dart';
import 'package:flutter_application_1/models/zona_model.dart';
import 'package:flutter_application_1/screens/tanaman/zona/zona_form_page.dart';
import 'package:flutter_application_1/services/zona_service.dart';
import 'package:flutter_application_1/widget/empty_state.dart';
import 'package:flutter_application_1/widget/status_badge.dart';

class ZonaListView extends StatefulWidget {
  final VoidCallback? onDataChanged;
  final ValueChanged<int>? onPilihZona;

  const ZonaListView({
    super.key,
    this.onDataChanged,
    this.onPilihZona,
  });

  @override
  State<ZonaListView> createState() => ZonaListViewState();
}

class ZonaListViewState extends State<ZonaListView> {
  final _service = ZonaService();
  List<Zona> _daftarZona = [];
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
      final data = await _service.getZona();
      if (!mounted) return;
      setState(() => _daftarZona = data);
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

  Future<void> bukaForm({Zona? zona}) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ZonaFormPage(zona: zona)),
    );

    if (berhasil == true) {
      await reload();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _hapusZona(Zona zona) async {
    final yakin = await konfirmasiHapus(
      context,
      judul: 'Hapus zona?',
      pesan:
          'Zona "${zona.nama}" akan dihapus. Tanaman di zona ini tetap tersimpan tanpa zona.',
    );
    if (!yakin) return;

    try {
      final pesan = await _service.hapusZona(zona.id);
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

    if (_daftarZona.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(height: tinggi * 0.12),
          const EmptyState(
            icon: Icons.grid_view_rounded,
            title: 'Belum ada zona',
            subtitle: 'Tekan "Tambah Zona" untuk mulai',
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: _daftarZona.length,
      itemBuilder: (context, index) => _kartuZona(_daftarZona[index]),
    );
  }

  Widget _kartuZona(Zona item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => widget.onPilihZona?.call(item.id),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.infoBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.grid_view_rounded,
                      color: AppColors.info, size: 24),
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
                      Row(
                        children: [
                          StatusBadge('${item.tanamanCount} tanaman sampel',
                              tone: StatusTone.info),
                          const Spacer(),
                          const Text('Lihat tanaman',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary)),
                          const Icon(Icons.chevron_right_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 4),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  icon: const Icon(Icons.more_vert_rounded,
                      color: AppColors.muted),
                  onSelected: (aksi) {
                    if (aksi == 'ubah') {
                      bukaForm(zona: item);
                    } else if (aksi == 'hapus') {
                      _hapusZona(item);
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
                        Text('Hapus',
                            style: TextStyle(color: AppColors.bahaya)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}