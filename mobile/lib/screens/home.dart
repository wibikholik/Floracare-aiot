import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/helper/json_helper.dart';
import 'package:flutter_application_1/methods/api.dart';
import 'package:flutter_application_1/models/monitoring_model.dart';
import 'package:flutter_application_1/screens/auth/login.dart';
import 'package:flutter_application_1/screens/deteksi/riwayat_deteksi_screen.dart';
import 'package:flutter_application_1/screens/deteksi/scan_deteksi_screen.dart';
import 'package:flutter_application_1/screens/monitoring/monitoring_screen.dart';
import 'package:flutter_application_1/screens/tanaman/tanaman_list_page.dart';
import 'package:flutter_application_1/services/monitoring_service.dart';
import 'package:flutter_application_1/services/penyiraman_service.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final _monitoring = MonitoringService();
  String namaPengguna = '';
  String emailPengguna = '';
  MonitoringZona? _data;
  bool _memuat = true;
  String? _error;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _muatPengguna();
    _muatRingkasan();
    _timer = Timer.periodic(
        const Duration(seconds: 15), (_) => _muatRingkasan(senyap: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _muatPengguna() async {
    SharedPreferences preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      namaPengguna = preferences.getString('name') ?? 'Petani';
      emailPengguna = preferences.getString('email') ?? '';
    });
  }

  Future<void> _muatRingkasan({bool senyap = false}) async {
    if (!senyap) {
      setState(() {
        _memuat = true;
        _error = null;
      });
    }
    try {
      final data = await _monitoring.ringkasanUtama();
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = null;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (!senyap || _data == null) _error = bersihkanError(e);
        _memuat = false;
      });
    }
  }

  Future<void> _logoutUser() async {
    try {
      await API().postRequest(route: '/logout', data: {});
    } catch (e) {
      debugPrint("Error logout server: $e");
    }
    SharedPreferences preferences = await SharedPreferences.getInstance();
    await preferences.clear();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const Login()),
    );
  }

  void _konfirmasiLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar Akun'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              _logoutUser();
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  void _buka(Widget halaman) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => halaman))
        .then((_) => _muatRingkasan(senyap: true));
  }

  Future<void> _bukaSiram(MonitoringZona z) async {
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SheetSiram(zona: z),
    );
    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Perintah siram untuk ${z.jenisTanaman} dikirim')),
      );
      _muatRingkasan(senyap: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.local_florist, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'FloraCare',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
      drawer: _drawer(),
      body: RefreshIndicator(
        onRefresh: _muatRingkasan,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Halo, $namaPengguna',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              'Ringkasan kondisi tanaman hari ini',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Ringkasan Monitoring',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MonitoringScreen()),
                  ),
                  child: const Text('Lihat detail'),
                ),
              ],
            ),
            ..._isiRingkasan(),
          ],
        ),
      ),
    );
  }

  Widget _drawer() {
    final inisial =
        namaPengguna.isNotEmpty ? namaPengguna[0].toUpperCase() : 'P';
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: Colors.green[700]),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                inisial,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.green[800],
                ),
              ),
            ),
            accountName: Text(
              namaPengguna,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            accountEmail: emailPengguna.isEmpty ? null : Text(emailPengguna),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _itemDrawer(
                  Icons.home,
                  'Beranda',
                  () => Navigator.pop(context),
                  terpilih: true,
                ),
                const Divider(),
                _itemDrawer(Icons.eco, 'Data Tanaman (1–3 Pot)',
                    () => _buka(const TanamanListPage())),
                _itemDrawer(Icons.camera_alt, 'Deteksi Hama & Penyakit',
                    () => _buka(const ScanDeteksiScreen())),
                _itemDrawer(Icons.history, 'Riwayat Deteksi Hama',
                    () => _buka(const RiwayatDeteksiScreen())),
                _itemDrawer(Icons.sensors, 'Monitoring & Otomasi',
                    () => _buka(const MonitoringScreen())),
              ],
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Keluar', style: TextStyle(color: Colors.red)),
            onTap: () {
              Navigator.pop(context);
              _konfirmasiLogout();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _itemDrawer(
    IconData icon,
    String judul,
    VoidCallback onTap, {
    bool terpilih = false,
  }) {
    return ListTile(
      leading: Icon(icon, color: terpilih ? Colors.green[700] : Colors.grey[700]),
      title: Text(
        judul,
        style: TextStyle(
          fontWeight: terpilih ? FontWeight.bold : FontWeight.normal,
          color: terpilih ? Colors.green[800] : Colors.black87,
        ),
      ),
      selected: terpilih,
      selectedTileColor: Colors.green[50],
      onTap: onTap,
    );
  }

  List<Widget> _isiRingkasan() {
    if (_memuat && _data == null) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null && _data == null) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _muatRingkasan,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ];
    }
    if (_data == null) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text(
            'Belum ada data tanaman. Tambahkan tanaman lewat menu Data Tanaman.',
            textAlign: TextAlign.center,
          ),
        ),
      ];
    }

    final z = _data!;
    return [
      if (z.alertHama != null) _bannerAlertHama(z),
      // 1. KAMERA ESP32-CAM DITEMPATKAN DI ATAS
      _kartuKameraEsp32(z),
      // 2. MONITORING DETAIL PER 1 TANAMAN DI BAWAHNYA
      _kartuUtamaTanaman(z),
    ];
  }

  // Banner Alert Hama dari ESP32-CAM -> klik langsung masuk ke halaman Deteksi Hama
  Widget _bannerAlertHama(MonitoringZona z) {
    final alert = z.alertHama!;
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ScanDeteksiScreen(
              tanamanId: alert.tanamanId,
              namaTanaman: alert.namaTanamanTerdeteksi ?? z.jenisTanaman,
              temuanAwal: alert,
            ),
          ),
        ).then((_) => _muatRingkasan(senyap: true));
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red.shade300),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red[100],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.bug_report, color: Colors.red[800], size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Peringatan Hama (ESP32-CAM)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red[900],
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${alert.hasilKlasifikasi} (${alert.tingkatKeyakinan.toStringAsFixed(0)}%) — Ketuk untuk buka Deteksi Hama & penanganan',
                    style: TextStyle(color: Colors.red[800], fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.red[800]),
          ],
        ),
      ),
    );
  }

  // Kartu Pemantauan Pertumbuhan Kamera ESP32-CAM (Paling Atas)
  Widget _kartuKameraEsp32(MonitoringZona z) {
    final cam = z.kameraEsp32;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.videocam, color: Colors.green[700]),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Kamera Pertumbuhan (ESP32-CAM)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                _label(
                  cam == null
                      ? 'Menunggu Foto Alat'
                      : (cam.terdeteksiHama ? 'Indikasi Hama' : 'Aktif'),
                  cam == null
                      ? Colors.orange
                      : (cam.terdeteksiHama ? Colors.red : Colors.green),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (cam == null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Icon(Icons.photo_camera_front,
                        size: 34, color: Colors.grey[500]),
                    const SizedBox(height: 6),
                    Text(
                      'Belum ada foto masuk dari ESP32-CAM.\nKamera otomatis aktif saat perangkat mengirim foto ke server.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[700], fontSize: 12),
                    ),
                  ],
                ),
              )
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    cam.fotoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.grey[200],
                      child: const Center(
                        child: Icon(Icons.broken_image, size: 40),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _kotakMetrikKamera(
                      Icons.eco,
                      '${cam.jumlahDaun} helai',
                      'Jumlah Daun',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _kotakMetrikKamera(
                      Icons.height,
                      '${cam.estimasiTinggiPersen.toStringAsFixed(1)}%',
                      'Proporsi Tinggi',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Status Pertumbuhan: ${cam.kondisiPertumbuhan}',
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Tangkapan terakhir: ${formatWaktu(cam.waktu)}',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Kartu Monitoring Detail Per 1 Tanaman (Tanpa Rata-Rata Tanah)
  Widget _kartuUtamaTanaman(MonitoringZona z) {
    final s = z.sensor;
    final aktif = z.perintahAktif;
    final oto = z.penyiramanOtomatis;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jenis Tanaman: ${z.jenisTanaman}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${z.jumlahTanaman} Tanaman Terdaftar (Maks. 3 Pot)',
                        style: TextStyle(
                          color: Colors.green[700],
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                _chipStatus(z.status),
              ],
            ),
            const SizedBox(height: 12),
            // Status Penyiraman Otomatis
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: oto.aktif ? Colors.green[50] : Colors.grey[100],
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: oto.aktif ? Colors.green.shade200 : Colors.grey.shade300,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    oto.sudahJalanHariIni
                        ? Icons.check_circle
                        : (oto.aktif ? Icons.schedule : Icons.pause_circle),
                    color: oto.aktif ? Colors.green[700] : Colors.grey[600],
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          oto.aktif
                              ? 'Penyiraman Otomatis: AKTIF'
                              : 'Penyiraman Otomatis: NONAKTIF',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: oto.aktif ? Colors.green[900] : Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          oto.sudahJalanHariIni
                              ? 'Sudah menyiram otomatis hari ini (${formatWaktu(oto.waktuTerakhir)} • ${oto.durasiTerakhirDetik ?? 0} dtk)'
                              : (oto.aktif
                                  ? 'Belum menyiram hari ini • Aktif jika kelembapan < ${oto.batasKelembapanMin?.toStringAsFixed(0) ?? '-'}%'
                                  : 'Aktifkan mode otomatis di menu Monitoring & Otomasi'),
                          style: TextStyle(fontSize: 11, color: Colors.grey[700]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            // Sensor Udara Lingkungan (DHT22)
            const Text(
              'Sensor Udara Lingkungan',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (s == null)
              Text(
                'Belum ada data sensor lingkungan',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _mini(Icons.thermostat, s.suhu, '°C', 'Suhu udara'),
                  ),
                  Expanded(
                    child: _mini(Icons.cloud, s.kelembapanUdara, '%',
                        'Kelembapan udara'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Update sensor: ${formatWaktu(s.waktu)}',
                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              ),
            ],
            const SizedBox(height: 14),
            // Detail Monitoring Per 1 Tanaman
            _monitoringPerTanaman(z),
            const SizedBox(height: 14),
            if (aktif != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _label(
                  aktif.menunggu
                      ? 'Menunggu alat mengeksekusi penyiraman...'
                      : 'Pompa sedang menyiram...',
                  Colors.blue,
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[600],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: aktif == null ? () => _bukaSiram(z) : null,
                icon: const Icon(Icons.water_drop),
                label: Text(
                  aktif == null
                      ? 'Siram Manual'
                      : (aktif.menunggu
                          ? 'Menunggu alat...'
                          : 'Sedang menyiram...'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Menampilkan kartu detail per masing-masing tanaman terdaftar (Pot 1, Pot 2, Pot 3)
  Widget _monitoringPerTanaman(MonitoringZona z) {
    final s = z.sensor;
    final jumlahBaris =
        z.tanaman.isNotEmpty ? z.tanaman.length : z.sampel.length;

    if (jumlahBaris == 0) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'Belum ada tanaman terdaftar. Tambahkan 1–3 tanaman di menu Data Tanaman.',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Detail Monitoring per Tanaman',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        ...List.generate(jumlahBaris, (idx) {
          final tanaman = idx < z.tanaman.length ? z.tanaman[idx] : null;
          final sampel = idx < z.sampel.length ? z.sampel[idx] : null;

          // Ambil pembacaan sensor pot spesifik; jika perangkat hanya mengirim 1 sensor global untuk tanaman pertama, tampilkan datanya
          final double? kelembapanPot = sampel?.kelembapanTanah ??
              (idx == 0 ? s?.kelembapanTanah : null);
          final double? phPot =
              sampel?.phTanah ?? (idx == 0 ? s?.phTanah : null);

          final judulTanaman = tanaman != null
              ? 'Pot ${idx + 1} · ${tanaman.nama}'
              : (sampel?.nama.isNotEmpty == true
                  ? sampel!.nama
                  : 'Pot ${idx + 1}');

          return Container(
            width: double.infinity,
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
                    Icon(Icons.local_florist,
                        size: 16, color: Colors.green[700]),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        judulTanaman,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (tanaman?.kategori != null)
                      Text(
                        tanaman!.kategori!,
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _mini(
                        Icons.water_drop,
                        kelembapanPot,
                        '%',
                        'Kelembapan tanah',
                      ),
                    ),
                    Expanded(
                      child: _mini(
                        Icons.science,
                        phPot,
                        '',
                        'pH tanah',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    value: ((kelembapanPot ?? 0) / 100).clamp(0.0, 1.0),
                    backgroundColor: Colors.grey[300],
                    color: Colors.teal,
                  ),
                ),
                if (kelembapanPot == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Menunggu pembacaan sensor pot ${idx + 1}',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _kotakMetrikKamera(IconData icon, String nilai, String label) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.green[700], size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nilai,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
              Text(label,
                  style: TextStyle(fontSize: 11, color: Colors.grey[700])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mini(IconData icon, double? nilai, String satuan, String label) {
    return Column(
      children: [
        Icon(icon, size: 22, color: Colors.teal[600]),
        const SizedBox(height: 4),
        Text(
          nilai == null ? '-' : '${nilai.toStringAsFixed(1)}$satuan',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ],
    );
  }

  Color _warnaStatus(String status) {
    switch (status) {
      case 'kering':
        return Colors.orange;
      case 'basah':
        return Colors.blue;
      case 'offline':
        return Colors.grey;
      default:
        return Colors.green;
    }
  }

  Widget _chipStatus(String status) {
    const teks = {
      'normal': 'Normal',
      'kering': 'Tanah kering',
      'basah': 'Terlalu basah',
      'offline': 'Alat offline',
    };
    return _label(teks[status] ?? status, _warnaStatus(status));
  }

  Widget _label(String teks, Color warna) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        teks,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: warna),
      ),
    );
  }
}

class _SheetSiram extends StatefulWidget {
  final MonitoringZona zona;
  const _SheetSiram({required this.zona});

  @override
  State<_SheetSiram> createState() => _SheetSiramState();
}

class _SheetSiramState extends State<_SheetSiram> {
  double _durasi = 30;
  bool _pupuk = false;
  bool _mengirim = false;
  String? _error;

  Future<void> _kirim() async {
    setState(() {
      _mengirim = true;
      _error = null;
    });
    try {
      await PenyiramanService().siram(
        widget.zona.zonaId,
        durasi: _durasi.round(),
        campurPupuk: _pupuk,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _mengirim = false;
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
            Text(
              'Siram Manual (${widget.zona.jenisTanaman})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (widget.zona.status == 'offline')
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Alat sedang offline. Perintah akan dijalankan saat alat kembali online.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            Text('Durasi: ${_durasi.round()} detik'),
            Slider(
              value: _durasi,
              min: 5,
              max: 300,
              divisions: 59,
              label: '${_durasi.round()} dtk',
              onChanged: (v) => setState(() => _durasi = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Campur pupuk'),
              value: _pupuk,
              onChanged: (v) => setState(() => _pupuk = v),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _mengirim ? null : _kirim,
                icon: const Icon(Icons.water_drop),
                label: Text(_mengirim ? 'Mengirim...' : 'Siram Sekarang'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}