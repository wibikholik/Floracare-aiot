// Simpan di: lib/screens/monitoring/monitoring_screen.dart
import 'package:flutter/material.dart';
import '../../helper/app_colors.dart';
import '../../helper/json_helper.dart';
import '../../helper/ui_helper.dart';
import '../../methods/api.dart';
import '../../models/monitoring_model.dart';
import '../../services/monitoring_service.dart';
import 'package:flutter_application_1/widget/deteksi_widgets.dart'
    show MunculHalus, appBarDeteksi, gayaTombolUtama;
import 'package:flutter_application_1/widget/empty_state.dart';
import 'package:flutter_application_1/widget/section_card.dart';
import 'package:flutter_application_1/widget/sensor_tile.dart';
import 'package:flutter_application_1/widget/status_badge.dart';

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
      // Data lama tetap tampil, beri tahu bahwa pembaruan gagal.
      if (_zona != null) showAppSnack(context, _error!);
    }
  }

  Future<void> _bukaAturOtomasi(MonitoringZona z) async {
    final disimpan = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.cream,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _SheetOtomasi(zona: z),
    );
    if (disimpan == true && mounted) {
      showAppSnack(context, 'Pengaturan ambang batas otomasi disimpan');
      _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: appBarDeteksi('Monitoring & Otomasi'),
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
    if (_loading && _zona == null) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 80),
          child: Center(
              child: CircularProgressIndicator(color: AppColors.primary)),
        ),
      ];
    }
    if (_error != null && _zona == null) {
      return [
        const SizedBox(height: 60),
        EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Gagal memuat monitoring',
            subtitle: _error),
        const SizedBox(height: 16),
        Center(
            child: TextButton(
                onPressed: _muat, child: const Text('Coba lagi'))),
      ];
    }
    if (_zona == null) {
      return const [
        SizedBox(height: 60),
        EmptyState(
            icon: Icons.sensors_off_rounded,
            title: 'Belum ada data tanaman / zona',
            subtitle: 'Tambahkan tanaman lewat menu Data Tanaman.'),
      ];
    }

    final z = _zona!;
    final jumlahPot =
        z.tanaman.isNotEmpty ? z.tanaman.length : z.sampel.length;

    return [
      MunculHalus(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _kartuZona(z),
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 10),
              child: Text('Kondisi Tiap Pot',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink)),
            ),
            if (jumlahPot == 0)
              const Padding(
                padding: EdgeInsets.only(bottom: 24, top: 8),
                child: EmptyState(
                    icon: Icons.local_florist_rounded,
                    title: 'Belum ada tanaman',
                    subtitle:
                        'Belum ada tanaman terdaftar atau data sampel sensor.'),
              )
            else
              ...List.generate(jumlahPot, (i) => _kartuPot(i, z)),
            const SizedBox(height: 4),
            _kartuOtomasi(z),
            if (_riwayat.length >= 2)
              Text(
                'Tercatat ${_riwayat.length} titik riwayat sensor dalam 24 jam terakhir.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
          ],
        ),
      ),
    ];
  }

  /// Kartu hijau: nama zona, status, dan sensor udara.
  Widget _kartuZona(MonitoringZona z) {
    const status = {
      'normal': ('Normal', StatusTone.aman),
      'kering': ('Tanah kering', StatusTone.waspada),
      'basah': ('Terlalu basah', StatusTone.info),
      'offline': ('Alat offline', StatusTone.netral),
    };
    final (teks, tone) = status[z.status] ?? (z.status, StatusTone.netral);
    final s = z.sensor;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(24)),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -24,
            child: Icon(Icons.eco_rounded,
                size: 140,
                color: AppColors.primaryLeaf.withValues(alpha: 0.45)),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(teks, tone: tone),
                const SizedBox(height: 10),
                Text(z.jenisTanaman,
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                Text(
                  '${z.jumlahTanaman} tanaman terdaftar • ${z.sampel.length} titik sensor',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.primarySoft),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: SensorTile(
                          icon: Icons.thermostat_rounded,
                          value: s?.suhu,
                          unit: '°C',
                          label: 'Suhu udara'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SensorTile(
                          icon: Icons.cloud_rounded,
                          value: s?.kelembapanUdara,
                          unit: '%',
                          label: 'Kelembapan udara'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Data terakhir: ${formatWaktu(s?.waktu)}',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.primarySoft)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Satu pot = gambar pot terisi air sesuai kelembapan tanah.
  Widget _kartuPot(int idx, MonitoringZona z) {
    final t = idx < z.tanaman.length ? z.tanaman[idx] : null;
    final sample = idx < z.sampel.length ? z.sampel[idx] : null;
    final s = z.sensor;
    final double? nilai =
        sample?.kelembapanTanah ?? (idx == 0 ? s?.kelembapanTanah : null);
    final double? ph = sample?.phTanah ?? (idx == 0 ? s?.phTanah : null);
    final min = z.batasKelembapanMin;
    final maks = z.batasKelembapanMaks;

    var statusPot = 'Menunggu sensor';
    var tone = StatusTone.netral;
    var warna = AppColors.muted;
    if (nilai != null) {
      if (min != null && nilai < min) {
        statusPot = 'Kering (< ${min.toStringAsFixed(0)}%)';
        tone = StatusTone.waspada;
        warna = AppColors.waspada;
      } else if (maks != null && nilai > maks) {
        statusPot = 'Basah (> ${maks.toStringAsFixed(0)}%)';
        tone = StatusTone.info;
        warna = AppColors.info;
      } else {
        statusPot = 'Ideal';
        tone = StatusTone.aman;
        warna = AppColors.aman;
      }
    }

    final judul = t != null
        ? 'Tanaman ${idx + 1}: ${t.nama}'
        : (sample?.nama.isNotEmpty == true ? sample!.nama : 'Pot ${idx + 1}');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: ((nilai ?? 0) / 100).clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (_, isi, __) => CustomPaint(
              size: const Size(76, 88),
              painter: _PotPainter(isi, warna),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                const SizedBox(height: 6),
                StatusBadge(statusPot, tone: tone),
                const SizedBox(height: 8),
                Text(nilai == null ? '–' : '${nilai.toStringAsFixed(1)}%',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: warna)),
                const Text('Kelembapan tanah',
                    style: TextStyle(fontSize: 11, color: AppColors.muted)),
              ],
            ),
          ),
          Container(
            width: 62,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                const Icon(Icons.science_rounded,
                    size: 18, color: AppColors.primary),
                const SizedBox(height: 4),
                Text(ph == null ? '–' : ph.toStringAsFixed(1),
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                const Text('pH tanah',
                    style: TextStyle(fontSize: 10, color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuOtomasi(MonitoringZona z) {
    String persen(num? v) =>
        v == null ? 'Belum diatur' : '${v.toStringAsFixed(0)}%';

    Widget baris(IconData icon, String kiri, String kanan) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(kiri,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.muted)),
              ),
              Text(kanan,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink)),
            ],
          ),
        );

    return SectionCard(
      icon: Icons.auto_mode_rounded,
      title: 'Penyiraman Otomatis',
      trailing: StatusBadge(z.otomatisAktif ? 'AKTIF' : 'NONAKTIF',
          tone: z.otomatisAktif ? StatusTone.aman : StatusTone.netral),
      child: Column(
        children: [
          baris(Icons.water_drop_outlined, 'Ambang penyiraman (Min)',
              persen(z.batasKelembapanMin)),
          baris(Icons.water_drop_rounded, 'Batas maksimum (Stop)',
              persen(z.batasKelembapanMaks)),
          baris(
              Icons.timer_outlined,
              'Durasi siram otomatis',
              z.durasiDetik == null
                  ? 'Belum diatur'
                  : '${z.durasiDetik} detik'),
          baris(Icons.hourglass_bottom_rounded, 'Jeda antar siram',
              z.jedaMenit == null ? 'Belum diatur' : '${z.jedaMenit} menit'),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: gayaTombolUtama(),
            onPressed: () => _bukaAturOtomasi(z),
            icon: const Icon(Icons.tune_rounded),
            label: const Text('Atur Ambang Batas'),
          ),
        ],
      ),
    );
  }
}

/// Pot tanaman dengan permukaan air bergelombang. [isi] 0.0 - 1.0.
class _PotPainter extends CustomPainter {
  final double isi;
  final Color warna;
  const _PotPainter(this.isi, this.warna);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final badan = Path()
      ..moveTo(w * 0.08, h * 0.22)
      ..lineTo(w * 0.92, h * 0.22)
      ..lineTo(w * 0.78, h * 0.94)
      ..quadraticBezierTo(w * 0.76, h, w * 0.68, h)
      ..lineTo(w * 0.32, h)
      ..quadraticBezierTo(w * 0.24, h, w * 0.22, h * 0.94)
      ..close();
    canvas.drawPath(badan, Paint()..color = AppColors.field);

    if (isi > 0) {
      final y = h - (h * 0.78) * isi;
      final air = Path()
        ..moveTo(0, y)
        ..quadraticBezierTo(w * 0.25, y - 5, w * 0.5, y)
        ..quadraticBezierTo(w * 0.75, y + 5, w, y)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.save();
      canvas.clipPath(badan);
      canvas.drawPath(air, Paint()..color = warna.withValues(alpha: 0.55));
      canvas.restore();
    }

    // Bibir pot
    canvas.drawRRect(
      RRect.fromLTRBR(
          0, h * 0.17, w, h * 0.28, const Radius.circular(6)),
      Paint()..color = AppColors.primary,
    );
    // Dua daun di atas pot
    final daun = Paint()..color = AppColors.primaryLeaf;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.5, h * 0.17)
        ..quadraticBezierTo(w * 0.22, h * 0.17, w * 0.22, 0)
        ..quadraticBezierTo(w * 0.48, 0, w * 0.5, h * 0.17)
        ..quadraticBezierTo(w * 0.52, 0, w * 0.78, 0)
        ..quadraticBezierTo(w * 0.78, h * 0.17, w * 0.5, h * 0.17),
      daun,
    );
  }

  @override
  bool shouldRepaint(covariant _PotPainter old) =>
      old.isi != isi || old.warna != warna;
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
      if (!mounted) return;
      if (res.statusCode == 200) {
        Navigator.pop(context, true);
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

  Widget _slider({
    required String judul,
    required String ket,
    required String nilai,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(judul,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink)),
                    Text(ket,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ),
              Text(nilai,
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary)),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.primarySoft,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
          20, 24, 20, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Atur Penyiraman Otomatis',
              style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: AppColors.primary,
            title: const Text('Aktifkan Penyiraman Otomatis'),
            subtitle: const Text(
                'Pompa menyala otomatis jika kelembapan tanah di bawah ambang minimum'),
            value: _aktif,
            onChanged: (v) => setState(() => _aktif = v),
          ),
          const SizedBox(height: 8),
          _slider(
            judul: 'Ambang minimum siram',
            ket: 'Mulai siram jika di bawah nilai ini',
            nilai: '${_minKelembapan.round()}%',
            value: _minKelembapan,
            min: 10,
            max: 80,
            divisions: 70,
            onChanged: (v) => setState(() {
              _minKelembapan = v;
              if (_maksKelembapan <= _minKelembapan) {
                _maksKelembapan = (_minKelembapan + 10).clamp(20, 95);
              }
            }),
          ),
          _slider(
            judul: 'Batas maksimum kelembapan',
            ket: 'Berhenti / aman jika di atas nilai ini',
            nilai: '${_maksKelembapan.round()}%',
            value: _maksKelembapan,
            min: 20,
            max: 95,
            divisions: 75,
            onChanged: (v) {
              if (v > _minKelembapan) setState(() => _maksKelembapan = v);
            },
          ),
          _slider(
            judul: 'Durasi siram otomatis',
            ket: 'Lama pompa menyala',
            nilai: '${_durasiDetik.round()} dtk',
            value: _durasiDetik,
            min: 5,
            max: 120,
            divisions: 23,
            onChanged: (v) => setState(() => _durasiDetik = v),
          ),
          _slider(
            judul: 'Jeda antar penyiraman',
            ket: 'Waktu tunggu sebelum siram lagi',
            nilai: '${_jedaMenit.round()} mnt',
            value: _jedaMenit,
            min: 5,
            max: 720,
            divisions: 143,
            onChanged: (v) => setState(() => _jedaMenit = v),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!,
                  style: const TextStyle(color: AppColors.bahaya)),
            ),
          const SizedBox(height: 4),
          FilledButton.icon(
            style: gayaTombolUtama(),
            onPressed: _menyimpan ? null : _simpan,
            icon: const Icon(Icons.save_rounded),
            label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan Pengaturan'),
          ),
        ],
      ),
    );
  }
}