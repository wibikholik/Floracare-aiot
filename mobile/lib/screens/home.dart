import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/helper/app_colors.dart';
import 'package:flutter_application_1/helper/json_helper.dart';
import 'package:flutter_application_1/helper/ui_helper.dart';
import 'package:flutter_application_1/methods/api.dart';
import 'package:flutter_application_1/models/monitoring_model.dart';
import 'package:flutter_application_1/screens/auth/login.dart';
import 'package:flutter_application_1/screens/deteksi/riwayat_deteksi_screen.dart';
import 'package:flutter_application_1/screens/deteksi/scan_deteksi_screen.dart';
import 'package:flutter_application_1/screens/monitoring/monitoring_screen.dart';
import 'package:flutter_application_1/screens/tanaman/tanaman_list_page.dart';
import 'package:flutter_application_1/services/monitoring_service.dart';
import 'package:flutter_application_1/services/penyiraman_service.dart';
import 'package:flutter_application_1/widget/section_card.dart';
import 'package:flutter_application_1/widget/sensor_tile.dart';
import 'package:flutter_application_1/widget/status_badge.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _monitoring = MonitoringService();
  String namaPengguna = '';
  String emailPengguna = '';
  MonitoringZona? _data;
  bool _memuat = true;
  String? _error;
  Timer? _timer;

  // ───────────────────────── Logika (tidak diubah) ─────────────────────────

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
    final preferences = await SharedPreferences.getInstance();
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
    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeRoute(const Login()));
  }

  void _konfirmasiLogout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk lagi untuk memantau tanaman.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: AppColors.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.bahaya),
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
    Navigator.pop(context); // tutup drawer
    Navigator.push(context, MaterialPageRoute(builder: (_) => halaman))
        .then((_) => _muatRingkasan(senyap: true));
  }

  Future<void> _bukaSiram(MonitoringZona z) async {
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _SheetSiram(zona: z),
    );
    if (berhasil == true && mounted) {
      showAppSnack(context, 'Perintah siram untuk ${z.jenisTanaman} dikirim');
      _muatRingkasan(senyap: true);
    }
  }

  String get _sapaan {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  // ───────────────────────────── Tampilan ─────────────────────────────

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.cream,
        drawer: _drawer(),
        body: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _muatRingkasan,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              _header(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Ringkasan Monitoring',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink)),
                        ),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const MonitoringScreen()),
                          ).then((_) => _muatRingkasan(senyap: true)),
                          child: const Text('Lihat detail',
                              style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ..._isiRingkasan(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Header hijau: menu, logo, avatar, sapaan, status singkat
  Widget _header() {
    final inisial =
        namaPengguna.isNotEmpty ? namaPengguna[0].toUpperCase() : 'P';
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Daun dekorasi
          Positioned(
            top: -10,
            right: -20,
            child: Transform.rotate(
              angle: 0.5,
              child: Icon(Icons.eco,
                  size: 140, color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          Positioned(
            bottom: 10,
            right: 90,
            child: Icon(Icons.eco,
                size: 44, color: AppColors.primaryLeaf.withValues(alpha: 0.8)),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Menu',
                        icon: const Icon(Icons.menu_rounded, color: Colors.white),
                        onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      ),
                      const Icon(Icons.local_florist,
                          color: AppColors.petal, size: 20),
                      const SizedBox(width: 6),
                      const Text('FloraCare',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800)),
                      const Spacer(),
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white,
                        child: Text(inisial,
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 18, 0, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_sapaan,
                            style: const TextStyle(
                                color: AppColors.primarySoft, fontSize: 13)),
                        const SizedBox(height: 2),
                        Text(
                          namaPengguna.isEmpty ? 'Halo!' : 'Halo, $namaPengguna',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 14),
                        _ringkasHeader(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Kotak status singkat di header
  Widget _ringkasHeader() {
    final z = _data;
    final teks = z == null
        ? (_memuat ? 'Memuat data tanaman…' : 'Belum ada data tanaman')
        : '${z.jenisTanaman} · ${z.jumlahTanaman} pot terpantau';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.spa_outlined, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(teks,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
          ),
          if (z != null) _badgeZona(z.status),
        ],
      ),
    );
  }

  Widget _drawer() {
    final inisial =
        namaPengguna.isNotEmpty ? namaPengguna[0].toUpperCase() : 'P';
    return Drawer(
      backgroundColor: AppColors.cream,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.primary,
            padding: EdgeInsets.fromLTRB(
                20, MediaQuery.of(context).padding.top + 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Text(inisial,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary)),
                ),
                const SizedBox(height: 12),
                Text(namaPengguna,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
                if (emailPengguna.isNotEmpty)
                  Text(emailPengguna,
                      style: const TextStyle(
                          color: AppColors.primarySoft, fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _itemDrawer(Icons.home_rounded, 'Beranda',
                    () => Navigator.pop(context),
                    terpilih: true),
                _itemDrawer(Icons.eco_outlined, 'Data Tanaman (1–3 Pot)',
                    () => _buka(const TanamanListPage())),
                _itemDrawer(Icons.camera_alt_outlined, 'Deteksi Hama & Penyakit',
                    () => _buka(const ScanDeteksiScreen())),
                _itemDrawer(Icons.history_rounded, 'Riwayat Deteksi Hama',
                    () => _buka(const RiwayatDeteksiScreen())),
                _itemDrawer(Icons.sensors_rounded, 'Monitoring & Otomasi',
                    () => _buka(const MonitoringScreen())),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              tileColor: AppColors.bahayaBg,
              leading: const Icon(Icons.logout_rounded, color: AppColors.bahaya),
              title: const Text('Keluar',
                  style: TextStyle(
                      color: AppColors.bahaya, fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(context);
                _konfirmasiLogout();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemDrawer(IconData icon, String judul, VoidCallback onTap,
      {bool terpilih = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        selected: terpilih,
        selectedTileColor: AppColors.primarySoft,
        leading:
            Icon(icon, color: terpilih ? AppColors.primary : AppColors.muted),
        title: Text(judul,
            style: TextStyle(
              fontWeight: terpilih ? FontWeight.w700 : FontWeight.w500,
              color: terpilih ? AppColors.primary : AppColors.ink,
            )),
        onTap: onTap,
      ),
    );
  }

  List<Widget> _isiRingkasan() {
    if (_memuat && _data == null) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(
              child: CircularProgressIndicator(color: AppColors.primary)),
        ),
      ];
    }
    if (_error != null && _data == null) {
      return [
        _kotakKosong(
          icon: Icons.cloud_off_rounded,
          teks: _error!,
          tombol: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: _muatRingkasan,
            child: const Text('Coba lagi'),
          ),
        ),
      ];
    }
    if (_data == null) {
      return [
        _kotakKosong(
          icon: Icons.local_florist_outlined,
          teks:
              'Belum ada data tanaman. Tambahkan tanaman lewat menu Data Tanaman.',
        ),
      ];
    }

    final z = _data!;
    return [
      if (z.alertHama != null) _bannerAlertHama(z),
      _kartuKameraEsp32(z),
      _kartuUtamaTanaman(z),
    ];
  }

  Widget _kotakKosong({required IconData icon, required String teks, Widget? tombol}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.muted),
          const SizedBox(height: 10),
          Text(teks,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted)),
          if (tombol != null) ...[const SizedBox(height: 14), tombol],
        ],
      ),
    );
  }

  // Peringatan hama → ketuk untuk buka Deteksi Hama
  Widget _bannerAlertHama(MonitoringZona z) {
    final alert = z.alertHama!;
    return Material(
      color: AppColors.bahayaBg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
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
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
                child: const Icon(Icons.bug_report_rounded,
                    color: AppColors.bahaya),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Terdeteksi indikasi hama',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.bahaya)),
                    const SizedBox(height: 2),
                    Text(
                      '${alert.hasilKlasifikasi} (${alert.tingkatKeyakinan.toStringAsFixed(0)}%) · ketuk untuk lihat penanganan',
                      style: const TextStyle(
                          color: AppColors.bahaya, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.bahaya),
            ],
          ),
        ),
      ),
    ).withBottomGap();
  }

  // Kamera pertumbuhan ESP32-CAM
  Widget _kartuKameraEsp32(MonitoringZona z) {
    final cam = z.kameraEsp32;
    return SectionCard(
      icon: Icons.videocam_rounded,
      title: 'Kamera Pertumbuhan',
      trailing: cam == null
          ? const StatusBadge('Menunggu foto', tone: StatusTone.waspada)
          : (cam.terdeteksiHama
              ? const StatusBadge('Indikasi hama', tone: StatusTone.bahaya)
              : const StatusBadge('Aktif', tone: StatusTone.aman)),
      child: cam == null
          ? Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(14)),
              child: const Column(
                children: [
                  Icon(Icons.photo_camera_outlined,
                      size: 34, color: AppColors.muted),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada foto dari ESP32-CAM.\nKamera aktif otomatis saat alat mengirim foto.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      cam.fotoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppColors.field,
                        child: const Center(
                          child: Icon(Icons.broken_image_outlined,
                              size: 40, color: AppColors.muted),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _metrikKamera(
                          Icons.eco, '${cam.jumlahDaun} helai', 'Jumlah daun'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _metrikKamera(
                          Icons.height_rounded,
                          '${cam.estimasiTinggiPersen.toStringAsFixed(1)}%',
                          'Proporsi tinggi'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Pertumbuhan: ${cam.kondisiPertumbuhan}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 2),
                Text('Tangkapan terakhir ${formatWaktu(cam.waktu)}',
                    style:
                        const TextStyle(fontSize: 11, color: AppColors.muted)),
              ],
            ),
    );
  }

  Widget _metrikKamera(IconData icon, String nilai, String label) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nilai,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: AppColors.ink)),
                Text(label,
                    style:
                        const TextStyle(fontSize: 11, color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Kartu utama: status, otomasi, sensor udara, tiap pot, tombol siram
  Widget _kartuUtamaTanaman(MonitoringZona z) {
    final s = z.sensor;
    final aktif = z.perintahAktif;
    final oto = z.penyiramanOtomatis;

    return SectionCard(
      icon: Icons.local_florist_rounded,
      title: z.jenisTanaman,
      trailing: _badgeZona(z.status),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${z.jumlahTanaman} tanaman terdaftar · maks. 3 pot',
              style: const TextStyle(fontSize: 12, color: AppColors.muted)),
          const SizedBox(height: 14),

          // Penyiraman otomatis
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: oto.aktif ? AppColors.amanBg : AppColors.field,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  oto.sudahJalanHariIni
                      ? Icons.check_circle_rounded
                      : (oto.aktif
                          ? Icons.schedule_rounded
                          : Icons.pause_circle_rounded),
                  color: oto.aktif ? AppColors.aman : AppColors.muted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        oto.aktif
                            ? 'Penyiraman otomatis aktif'
                            : 'Penyiraman otomatis nonaktif',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: oto.aktif ? AppColors.aman : AppColors.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        oto.sudahJalanHariIni
                            ? 'Sudah menyiram hari ini (${formatWaktu(oto.waktuTerakhir)} · ${oto.durasiTerakhirDetik ?? 0} dtk)'
                            : (oto.aktif
                                ? 'Menyiram saat kelembapan < ${oto.batasKelembapanMin?.toStringAsFixed(0) ?? '-'}%'
                                : 'Aktifkan di menu Monitoring & Otomasi'),
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Sensor udara (DHT22)
          const Text('Udara sekitar',
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 10),
          if (s == null)
            const Text('Belum ada data sensor lingkungan',
                style: TextStyle(color: AppColors.muted, fontSize: 12))
          else ...[
            Row(
              children: [
                Expanded(
                  child: SensorTile(
                      icon: Icons.thermostat_rounded,
                      value: s.suhu,
                      unit: '°C',
                      label: 'Suhu udara',
                      color: AppColors.waspada),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SensorTile(
                      icon: Icons.cloud_outlined,
                      value: s.kelembapanUdara,
                      unit: '%',
                      label: 'Kelembapan udara',
                      color: AppColors.info),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Diperbarui ${formatWaktu(s.waktu)}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
          const SizedBox(height: 18),

          _monitoringPerTanaman(z),
          const SizedBox(height: 6),

          if (aktif != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: StatusBadge(
                aktif.menunggu
                    ? 'Menunggu alat menjalankan penyiraman…'
                    : 'Pompa sedang menyiram…',
                tone: StatusTone.info,
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.field,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: aktif == null ? () => _bukaSiram(z) : null,
              icon: const Icon(Icons.water_drop_rounded),
              label: Text(
                aktif == null
                    ? 'Siram manual'
                    : (aktif.menunggu ? 'Menunggu alat…' : 'Sedang menyiram…'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Kartu per pot (Pot 1–3)
  Widget _monitoringPerTanaman(MonitoringZona z) {
    final s = z.sensor;
    final jumlahBaris =
        z.tanaman.isNotEmpty ? z.tanaman.length : z.sampel.length;

    if (jumlahBaris == 0) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: AppColors.field, borderRadius: BorderRadius.circular(14)),
        child: const Text(
          'Belum ada tanaman terdaftar. Tambahkan 1–3 tanaman di menu Data Tanaman.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Kondisi tiap pot',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
        const SizedBox(height: 10),
        ...List.generate(jumlahBaris, (idx) {
          final tanaman = idx < z.tanaman.length ? z.tanaman[idx] : null;
          final sampel = idx < z.sampel.length ? z.sampel[idx] : null;
          final double? kelembapanPot = sampel?.kelembapanTanah ??
              (idx == 0 ? s?.kelembapanTanah : null);
          final double? phPot =
              sampel?.phTanah ?? (idx == 0 ? s?.phTanah : null);
          final judul = tanaman != null
              ? tanaman.nama
              : (sampel?.nama.isNotEmpty == true ? sampel!.nama : 'Tanaman');

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.field, width: 1.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10)),
                      child: Text('${idx + 1}',
                          style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(judul,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink)),
                    ),
                    if (tanaman?.kategori != null)
                      StatusBadge(tanaman!.kategori!),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SensorTile(
                          icon: Icons.water_drop_outlined,
                          value: kelembapanPot,
                          unit: '%',
                          label: 'Kelembapan tanah',
                          color: AppColors.info),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SensorTile(
                          icon: Icons.science_outlined,
                          value: phPot,
                          label: 'pH tanah'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 6,
                    value: ((kelembapanPot ?? 0) / 100).clamp(0.0, 1.0),
                    backgroundColor: AppColors.field,
                    color: AppColors.info,
                  ),
                ),
                if (kelembapanPot == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('Menunggu pembacaan sensor pot ${idx + 1}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted)),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _badgeZona(String status) => switch (status) {
        'kering' => const StatusBadge('Tanah kering', tone: StatusTone.waspada),
        'basah' => const StatusBadge('Terlalu basah', tone: StatusTone.info),
        'offline' => const StatusBadge('Alat offline'),
        'normal' => const StatusBadge('Normal', tone: StatusTone.aman),
        _ => StatusBadge(status),
      };
}

extension _Gap on Widget {
  Widget withBottomGap() =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: this);
}

// ───────────────────── Bottom sheet siram manual ─────────────────────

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
          20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.field,
                    borderRadius: BorderRadius.circular(99)),
              ),
            ),
            const SizedBox(height: 16),
            Text('Siram manual · ${widget.zona.jenisTanaman}',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink)),
            const SizedBox(height: 12),
            if (widget.zona.status == 'offline')
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: AppColors.waspadaBg,
                    borderRadius: BorderRadius.circular(12)),
                child: const Text(
                  'Alat sedang offline. Perintah dijalankan saat alat kembali online.',
                  style: TextStyle(fontSize: 12, color: AppColors.waspada),
                ),
              ),
            Row(
              children: [
                const Text('Durasi',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: AppColors.ink)),
                const Spacer(),
                Text('${_durasi.round()} detik',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
            Slider(
              value: _durasi,
              min: 5,
              max: 300,
              divisions: 59,
              activeColor: AppColors.primary,
              inactiveColor: AppColors.field,
              label: '${_durasi.round()} dtk',
              onChanged: (v) => setState(() => _durasi = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.primary,
              title: const Text('Campur pupuk'),
              value: _pupuk,
              onChanged: (v) => setState(() => _pupuk = v),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.bahaya)),
              ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _mengirim ? null : _kirim,
                icon: const Icon(Icons.water_drop_rounded),
                label: Text(_mengirim ? 'Mengirim…' : 'Siram sekarang',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}