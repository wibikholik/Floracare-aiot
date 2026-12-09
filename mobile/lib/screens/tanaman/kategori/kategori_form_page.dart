import 'package:flutter/material.dart';
import 'package:flutter_application_1/helper/ui_helper.dart';
import 'package:flutter_application_1/models/kategori_model.dart';
import 'package:flutter_application_1/services/kategori_service.dart';
import 'package:flutter_application_1/widget/app_form.dart';
import 'package:flutter_application_1/widget/auth_button.dart';

class KategoriFormPage extends StatefulWidget {
  final Kategori? kategori;

  const KategoriFormPage({super.key, this.kategori});

  @override
  State<KategoriFormPage> createState() => _KategoriFormPageState();
}

class _KategoriFormPageState extends State<KategoriFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = KategoriService();

  late final TextEditingController _namaController;
  late final TextEditingController _deskripsiController;
  bool _isSubmitting = false;

  bool get _isEdit => widget.kategori != null;

  // ───────────────────────── Logika (tidak diubah) ─────────────────────────

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.kategori?.nama ?? '');
    _deskripsiController =
        TextEditingController(text: widget.kategori?.deskripsi ?? '');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final nama = _namaController.text.trim();
    final deskripsi = _deskripsiController.text.trim();

    final body = <String, dynamic>{
      'nama_kategori': nama,
      'nama': nama,
      'deskripsi': deskripsi.isEmpty ? null : deskripsi,
      'keterangan': deskripsi.isEmpty ? null : deskripsi,
    };

    try {
      final pesan = _isEdit
          ? await _service.ubahKategori(widget.kategori!.id, body)
          : await _service.tambahKategori(body);

      if (!mounted) return;
      showAppSnack(context, pesan);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      showAppSnack(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // ───────────────────────────── Tampilan ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    return FormScaffold(
      title: _isEdit ? 'Ubah Kategori' : 'Tambah Kategori',
      subtitle: 'Kelompokkan tanaman agar mudah dicari',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _namaController,
              label: 'Nama kategori *',
              hint: 'Contoh: Tanaman Hias Daun',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama kategori wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            AppTextField(
              controller: _deskripsiController,
              label: 'Deskripsi / keterangan',
              hint: 'Contoh: Kelompok tanaman hias berdaun lebar',
              maxLines: 3,
            ),
            const SizedBox(height: 28),
            AuthButton(
              text: _isEdit ? 'Simpan perubahan' : 'Simpan kategori',
              onPressed: _simpan,
              isLoading: _isSubmitting,
            ),
          ],
        ),
      ),
    );
  }
}