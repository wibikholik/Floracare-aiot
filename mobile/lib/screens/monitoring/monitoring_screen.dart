import 'package:flutter/material.dart';
import 'package:flutter_application_1/helper/json_helper.dart';
import 'package:flutter_application_1/methods/api.dart';
import 'package:flutter_application_1/models/monitoring_model.dart';
import 'package:flutter_application_1/services/monitoring_service.dart';

class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen> {
  final _service = MonitoringService();
  MonitoringZona? _zona;
  List<TitikSensor> _riwayat = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.ringkasanUtama();
      List<TitikSensor> grafik = [];
      if (data != null) {
        grafik = await _service.riwayatSensor(data.zonaId, jam: 24);
      }
      if (!mounted) return;
      setState(() {
        _zona = data;
        _riwayat = grafik;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = bersihkanError(e);
        _loading = false;
      });
    }
  }

  Future<void> _bukaAturOtomasi(MonitoringZona z) async {
    final disimpan = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SheetOtomasi(zona: z),
    );
    if (disimpan == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan ambang batas otomasi disimpan')),
      );
      _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
        title: const Text('Monitoring & Otomasi'),
      ),
      body: RefreshIndicator(
        onRefresh: _muat,
        child: _body(),
      ),
    );
  }

  Widget _body() {
    if (_loading && _zona == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _zona == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _muat, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }
    if (_zona == null) {
      return const Center(child: Text('Belum ada data tanaman / zona'));
    }

    final z = _zona!;
    final s = z.sensor;
    final jumlahBaris =
        z.tanaman.isNotEmpty ? z.tanaman.length : z.sampel.length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          elevation: 0.5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Jenis Tanaman
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            z.jenisTanaman,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${z.jumlahTanaman} tanaman terdaftar • ${z.sampel.length} titik sensor',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.green[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _chipStatus(z.status),
                  ],
                ),
                const SizedBox(height: 16),

                // Sensor Udara Lingkungan
                const Text(
                  'Sensor Lingkungan Udara',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _metrik(
                        Icons.thermostat,
                        s?.suhu,
                        '°C',
                        'Suhu udara',
                      ),
                    ),
                    Expanded(
                      child: _metrik(
                        Icons.cloud,
                        s?.kelembapanUdara,
                        '%',
                        'Kelembapan udara',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Data terakhir: ${formatWaktu(s?.waktu)}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
                const Divider(height: 24),

                // Detail per 1 Tanaman (bukan rata-rata)
                const Text(
                  'Detail Sensor per 1 Tanaman',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (jumlahBaris == 0)
                  Text(
                    'Belum ada tanaman terdaftar atau data sampel sensor.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  )
                else
                  ...List.generate(jumlahBaris, (idx) {
                    final t = idx < z.tanaman.length ? z.tanaman[idx] : null;
                    final sample = idx < z.sampel.length ? z.sampel[idx] : null;
                    return _kartuPerTanaman(idx, t, sample, z);
                  }),

                const Divider(height: 24),

                // Informasi & Pengaturan Ambang Batas Otomasi
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Informasi & Ambang Batas Otomasi',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _bukaAturOtomasi(z),
                      icon: const Icon(Icons.tune, size: 18),
                      label: const Text('Atur'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      _barisInfo(
                        'Status Otomatis',
                        z.otomatisAktif ? 'AKTIF' : 'NONAKTIF',
                      ),
                      _barisInfo(
                        'Ambang penyiraman (Min)',
                        z.batasKelembapanMin == null
                            ? 'Belum diatur'
                            : '${z.batasKelembapanMin!.toStringAsFixed(0)}%',
                      ),
                      _barisInfo(
                        'Batas maksimum (Stop)',
                        z.batasKelembapanMaks == null
                            ? 'Belum diatur'
                            : '${z.batasKelembapanMaks!.toStringAsFixed(0)}%',
                      ),
                      _barisInfo(
                        'Durasi siram otomatis',
                        z.durasiDetik == null
                            ? 'Belum diatur'
                            : '${z.durasiDetik} detik',
                      ),
                      _barisInfo(
                        'Jeda antar siram',
                        z.jedaMenit == null
                            ? 'Belum diatur'
                            : '${z.jedaMenit} menit',
                      ),
                    ],
                  ),
                ),
                if (_riwayat.length >= 2) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Tercatat ${_riwayat.length} titik riwayat sensor dalam 24 jam terakhir.',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _kartuPerTanaman(
    int idx,
    TanamanRingkas? t,
    SampelPot? sample,
    MonitoringZona z,
  ) {
    final s = z.sensor;
    final double? nilai =
        sample?.kelembapanTanah ?? (idx == 0 ? s?.kelembapanTanah : null);
    final double? ph = sample?.phTanah ?? (idx == 0 ? s?.phTanah : null);

    String statusPot = 'Menunggu sensor';
    Color warnaPot = Colors.grey;
    if (nilai != null) {
      if (z.batasKelembapanMin != null && nilai < z.batasKelembapanMin!) {
        statusPot = 'Kering (< ${z.batasKelembapanMin!.toStringAsFixed(0)}%)';
        warnaPot = Colors.orange;
      } else if (z.batasKelembapanMaks != null &&
          nilai > z.batasKelembapanMaks!) {
        statusPot = 'Basah (> ${z.batasKelembapanMaks!.toStringAsFixed(0)}%)';
        warnaPot = Colors.blue;
      } else {
        statusPot = 'Ideal';
        warnaPot = Colors.green;
      }
    }

    final judul = t != null
        ? 'Tanaman ${idx + 1}: ${t.nama}'
        : (sample?.nama.isNotEmpty == true ? sample!.nama : 'Pot ${idx + 1}');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: warnaPot.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusPot,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: warnaPot),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _metrik(
                    Icons.water_drop, nilai, '%', 'Kelembapan tanah'),
              ),
              Expanded(
                child: _metrik(Icons.science, ph, '', 'pH tanah'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metrik(IconData icon, double? val, String unit, String label) {
    return Row(
      children: [
        Icon(icon, color: Colors.teal[700], size: 22),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              val == null ? '-' : '${val.toStringAsFixed(1)} $unit'.trim(),
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            Text(label,
                style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          ],
        ),
      ],
    );
  }

  Widget _barisInfo(String kiri, String kanan) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
              child: Text(kiri,
                  style: TextStyle(fontSize: 12, color: Colors.grey[700]))),
          Text(kanan,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _chipStatus(String status) {
    const teks = {
      'normal': 'Normal',
      'kering': 'Tanah kering',
      'basah': 'Terlalu basah',
      'offline': 'Alat offline',
    };
    final warna = status == 'kering'
        ? Colors.orange
        : (status == 'basah'
            ? Colors.blue
            : (status == 'offline' ? Colors.grey : Colors.green));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        teks[status] ?? status,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.bold, color: warna),
      ),
    );
  }
}

// Bottom Sheet Pengaturan Ambang Batas Penyiraman Otomatis
class _SheetOtomasi extends StatefulWidget {
  final MonitoringZona zona;
  const _SheetOtomasi({required this.zona});

  @override
  State<_SheetOtomasi> createState() => _SheetOtomasiState();
}

class _SheetOtomasiState extends State<_SheetOtomasi> {
  late bool _aktif;
  late double _minKelembapan;
  late double _maksKelembapan;
  late double _durasiDetik;
  late double _jedaMenit;
  bool _menyimpan = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _aktif = widget.zona.otomatisAktif;
    _minKelembapan = (widget.zona.batasKelembapanMin ?? 40).clamp(10, 80);
    _maksKelembapan = (widget.zona.batasKelembapanMaks ?? 75).clamp(20, 95);
    _durasiDetik = (widget.zona.durasiDetik ?? 15).toDouble().clamp(5, 120);
    _jedaMenit = (widget.zona.jedaMenit ?? 60).toDouble().clamp(5, 720);
  }

  Future<void> _simpan() async {
    setState(() {
      _menyimpan = true;
      _error = null;
    });
    try {
      final res = await API().putRequest(
        route: '/zona/${widget.zona.zonaId}/otomasi',
        data: {
          'otomatis_aktif': _aktif,
          'batas_kelembapan_min': _minKelembapan.round(),
          'batas_kelembapan_maks': _maksKelembapan.round(),
          'durasi_detik': _durasiDetik.round(),
          'jeda_menit': _jedaMenit.round(),
        },
      );
      final body = decodeBody(res.body);
      if (res.statusCode == 200) {
        if (mounted) Navigator.pop(context, true);
      } else {
        setState(() {
          _menyimpan = false;
          _error = parseApiError(body, 'Gagal menyimpan pengaturan otomasi');
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _error = bersihkanError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Atur Ambang Batas Penyiraman Otomatis',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aktifkan Penyiraman Otomatis'),
              subtitle: const Text(
                  'Pompa menyala otomatis jika kelembapan tanah di bawah ambang minimum'),
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
            ),
            const Divider(),
            Text(
                'Ambang Minimum Siram: ${_minKelembapan.round()}% (Mulai siram jika < ${_minKelembapan.round()}%)'),
            Slider(
              value: _minKelembapan,
              min: 10,
              max: 80,
              divisions: 70,
              onChanged: (v) {
                setState(() {
                  _minKelembapan = v;
                  if (_maksKelembapan <= _minKelembapan) {
                    _maksKelembapan = (_minKelembapan + 10).clamp(20, 95);
                  }
                });
              },
            ),
            Text(
                'Batas Maksimum Kelembapan: ${_maksKelembapan.round()}% (Berhenti/aman jika > ${_maksKelembapan.round()}%)'),
            Slider(
              value: _maksKelembapan,
              min: 20,
              max: 95,
              divisions: 75,
              onChanged: (v) {
                if (v > _minKelembapan) {
                  setState(() => _maksKelembapan = v);
                }
              },
            ),
            Text('Durasi Siram Otomatis: ${_durasiDetik.round()} detik'),
            Slider(
              value: _durasiDetik,
              min: 5,
              max: 120,
              divisions: 23,
              onChanged: (v) => setState(() => _durasiDetik = v),
            ),
            Text('Jeda Antar Penyiraman: ${_jedaMenit.round()} menit'),
            Slider(
              value: _jedaMenit,
              min: 5,
              max: 720,
              divisions: 143,
              onChanged: (v) => setState(() => _jedaMenit = v),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                ),
                onPressed: _menyimpan ? null : _simpan,
                icon: const Icon(Icons.save),
                label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan Pengaturan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}