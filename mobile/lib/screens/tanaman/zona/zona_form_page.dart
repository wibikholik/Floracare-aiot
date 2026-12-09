import 'package:flutter/material.dart';
import 'package:flutter_application_1/helper/ui_helper.dart';
import 'package:flutter_application_1/models/zona_model.dart';
import 'package:flutter_application_1/services/zona_service.dart';
import 'package:flutter_application_1/widget/app_form.dart';
import 'package:flutter_application_1/widget/auth_button.dart';

class ZonaFormPage extends StatefulWidget {
  final Zona? zona;

  const ZonaFormPage({super.key, this.zona});

  @override
  State<ZonaFormPage> createState() => _ZonaFormPageState();
}

class _ZonaFormPageState extends State<ZonaFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _service = ZonaService();

  late final TextEditingController _namaController;
  late final TextEditingController _deskripsiController;
  bool _isSubmitting = false;

  bool get _isEdit => widget.zona != null;

  // ───────────────────────── Logika (tidak diubah) ─────────────────────────

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.zona?.nama ?? '');
    _deskripsiController =
        TextEditingController(text: widget.zona?.deskripsi ?? '');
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
      'nama_zona': nama,
      'nama': nama,
      'deskripsi': deskripsi.isEmpty ? null : deskripsi,
      'keterangan': deskripsi.isEmpty ? null : deskripsi,
    };

    try {
      final pesan = _isEdit
          ? await _service.ubahZona(widget.zona!.id, body)
          : await _service.tambahZona(body);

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
      title: _isEdit ? 'Ubah Zona' : 'Tambah Zona',
      subtitle: 'Tentukan area penempatan tanaman',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: _namaController,
              label: 'Nama zona *',
              hint: 'Contoh: Zona 1',
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama zona wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            AppTextField(
              controller: _deskripsiController,
              label: 'Deskripsi / keterangan zona',
              hint: 'Contoh: Area penempatan tanaman zona 1',
              maxLines: 3,
            ),
            const SizedBox(height: 28),
            AuthButton(
              text: _isEdit ? 'Simpan perubahan' : 'Simpan zona',
              onPressed: _simpan,
              isLoading: _isSubmitting,
            ),
          ],
        ),
      ),
    );
  }
}