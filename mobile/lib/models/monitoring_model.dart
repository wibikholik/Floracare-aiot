import 'package:flutter_application_1/helper/json_helper.dart';
import 'package:flutter_application_1/models/deteksi_penyakit.dart';

class SensorData {
  final double? suhu;
  final double? kelembapanUdara;
  final double? kelembapanTanah;
  final double? phTanah;
  final DateTime? waktu;

  SensorData({
    this.suhu,
    this.kelembapanUdara,
    this.kelembapanTanah,
    this.phTanah,
    this.waktu,
  });

  factory SensorData.fromJson(Map<String, dynamic> j) => SensorData(
        suhu: toDoubleOrNull(j['suhu']),
        kelembapanUdara: toDoubleOrNull(j['kelembapan_udara']),
        kelembapanTanah: toDoubleOrNull(j['kelembapan_tanah']),
        phTanah: toDoubleOrNull(j['ph_tanah']),
        waktu: toWaktu(j['waktu'] ?? j['created_at']),
      );
}

class SampelPot {
  final int sampelSensorId;
  final int? nomor;
  final String nama;
  final double? kelembapanTanah;
  final double? phTanah;

  SampelPot({
    required this.sampelSensorId,
    this.nomor,
    required this.nama,
    this.kelembapanTanah,
    this.phTanah,
  });

  factory SampelPot.fromJson(Map<String, dynamic> j) => SampelPot(
        sampelSensorId: toIntValue(j['sampel_sensor_id']),
        nomor: j['nomor'] != null ? toIntValue(j['nomor']) : null,
        nama: (j['nama'] ?? '').toString(),
        kelembapanTanah: toDoubleOrNull(j['kelembapan_tanah']),
        phTanah: toDoubleOrNull(j['ph_tanah']),
      );
}

// Alias agar monitoring_screen.dart yang memakai nama SampelSensorData tetap kompatibel
typedef SampelSensorData = SampelPot;

class TanamanRingkas {
  final int id;
  final String nama;
  final String? jenis;
  final String? kategori;

  TanamanRingkas({
    required this.id,
    required this.nama,
    this.jenis,
    this.kategori,
  });

  factory TanamanRingkas.fromJson(Map<String, dynamic> j) => TanamanRingkas(
        id: toIntValue(j['id']),
        nama: (j['nama'] ?? '').toString(),
        jenis: j['jenis']?.toString(),
        kategori: j['kategori']?.toString(),
      );
}

class StatusSiramOtomatis {
  final bool aktif;
  final bool sudahJalanHariIni;
  final DateTime? waktuTerakhir;
  final int? durasiTerakhirDetik;
  final double? batasKelembapanMin;
  final double? batasKelembapanMaks;
  final int? durasiDetik;
  final int? jedaMenit;

  StatusSiramOtomatis({
    this.aktif = false,
    this.sudahJalanHariIni = false,
    this.waktuTerakhir,
    this.durasiTerakhirDetik,
    this.batasKelembapanMin,
    this.batasKelembapanMaks,
    this.durasiDetik,
    this.jedaMenit,
  });

  factory StatusSiramOtomatis.fromJson(Map<String, dynamic> j) =>
      StatusSiramOtomatis(
        aktif: toBoolValue(j['aktif']),
        sudahJalanHariIni: toBoolValue(j['sudah_jalan_hari_ini']),
        waktuTerakhir: toWaktu(j['waktu_terakhir']),
        durasiTerakhirDetik: j['durasi_terakhir_detik'] != null
            ? toIntValue(j['durasi_terakhir_detik'])
            : null,
        batasKelembapanMin: toDoubleOrNull(j['batas_kelembapan_min']),
        batasKelembapanMaks: toDoubleOrNull(j['batas_kelembapan_maks']),
        durasiDetik:
            j['durasi_detik'] != null ? toIntValue(j['durasi_detik']) : null,
        jedaMenit: j['jeda_menit'] != null ? toIntValue(j['jeda_menit']) : null,
      );
}

class KameraEsp32Data {
  final int id;
  final String fotoUrl;
  final int jumlahDaun;
  final double estimasiTinggiPersen;
  final String kondisiPertumbuhan;
  final bool terdeteksiHama;
  final DateTime? waktu;

  KameraEsp32Data({
    required this.id,
    required this.fotoUrl,
    required this.jumlahDaun,
    required this.estimasiTinggiPersen,
    required this.kondisiPertumbuhan,
    required this.terdeteksiHama,
    this.waktu,
  });

  factory KameraEsp32Data.fromJson(Map<String, dynamic> j) => KameraEsp32Data(
        id: toIntValue(j['id']),
        fotoUrl: (j['foto_url'] ?? '').toString(),
        jumlahDaun: toIntValue(j['jumlah_daun']),
        estimasiTinggiPersen: toDoubleOrNull(j['estimasi_tinggi_persen']) ?? 0.0,
        kondisiPertumbuhan: (j['kondisi_pertumbuhan'] ?? 'Normal').toString(),
        terdeteksiHama: toBoolValue(j['terdeteksi_hama']),
        waktu: toWaktu(j['waktu']),
      );
}

class PerintahAktif {
  final int id;
  final String sumber;
  final String status; // pending | dikirim
  final int durasiDetik;

  PerintahAktif({
    required this.id,
    required this.sumber,
    required this.status,
    required this.durasiDetik,
  });

  bool get menunggu => status == 'pending';

  factory PerintahAktif.fromJson(Map<String, dynamic> j) => PerintahAktif(
        id: toIntValue(j['id']),
        sumber: (j['sumber'] ?? '').toString(),
        status: (j['status'] ?? '').toString(),
        durasiDetik: toIntValue(j['durasi_detik']),
      );
}

class MonitoringZona {
  final int zonaId;
  final String jenisTanaman;
  final List<TanamanRingkas> tanaman;
  final int jumlahTanaman;
  final String status; // normal | kering | basah | offline
  final SensorData? sensor;
  final List<SampelPot> sampel;
  final StatusSiramOtomatis penyiramanOtomatis;
  final PerintahAktif? perintahAktif;
  final KameraEsp32Data? kameraEsp32;
  final DeteksiPenyakit? alertHama;

  MonitoringZona({
    required this.zonaId,
    required this.jenisTanaman,
    this.tanaman = const [],
    this.jumlahTanaman = 0,
    required this.status,
    this.sensor,
    this.sampel = const [],
    required this.penyiramanOtomatis,
    this.perintahAktif,
    this.kameraEsp32,
    this.alertHama,
  });

  // Getter kompatibilitas untuk layar lama (monitoring_screen.dart)
  String get namaZona => jenisTanaman;
  bool get otomatisAktif => penyiramanOtomatis.aktif;
  double? get batasKelembapanMin => penyiramanOtomatis.batasKelembapanMin;
  double? get batasKelembapanMaks => penyiramanOtomatis.batasKelembapanMaks;
  int? get durasiDetik => penyiramanOtomatis.durasiDetik;
  int? get jedaMenit => penyiramanOtomatis.jedaMenit;

  factory MonitoringZona.fromJson(Map<String, dynamic> j) => MonitoringZona(
        zonaId: toIntValue(j['zona_id']),
        jenisTanaman:
            (j['jenis_tanaman'] ?? j['nama_zona'] ?? 'Tanaman Utama').toString(),
        tanaman: ((j['tanaman'] as List?) ?? [])
            .map((e) => TanamanRingkas.fromJson(e as Map<String, dynamic>))
            .toList(),
        jumlahTanaman: toIntValue(j['jumlah_tanaman']),
        status: (j['status'] ?? 'offline').toString(),
        sensor: j['sensor'] is Map<String, dynamic>
            ? SensorData.fromJson(j['sensor'])
            : null,
        sampel: ((j['sampel'] as List?) ?? [])
            .map((e) => SampelPot.fromJson(e as Map<String, dynamic>))
            .toList(),
        penyiramanOtomatis: j['penyiraman_otomatis'] is Map<String, dynamic>
            ? StatusSiramOtomatis.fromJson(j['penyiraman_otomatis'])
            : StatusSiramOtomatis(
                aktif: toBoolValue(j['otomatis_aktif']),
                batasKelembapanMin: toDoubleOrNull(j['batas_kelembapan_min']),
                batasKelembapanMaks: toDoubleOrNull(j['batas_kelembapan_maks']),
                durasiDetik: j['durasi_detik'] != null
                    ? toIntValue(j['durasi_detik'])
                    : null,
                jedaMenit: j['jeda_menit'] != null
                    ? toIntValue(j['jeda_menit'])
                    : null,
              ),
        perintahAktif: j['perintah_aktif'] is Map<String, dynamic>
            ? PerintahAktif.fromJson(j['perintah_aktif'])
            : null,
        kameraEsp32: j['kamera_esp32'] is Map<String, dynamic>
            ? KameraEsp32Data.fromJson(j['kamera_esp32'])
            : null,
        alertHama: j['alert_hama'] is Map<String, dynamic>
            ? DeteksiPenyakit.fromJson(j['alert_hama'])
            : null,
      );
}

class TitikSensor {
  final double kelembapanTanah;
  final DateTime? waktu;

  TitikSensor({required this.kelembapanTanah, this.waktu});
}