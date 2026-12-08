import 'package:flutter_application_1/helper/json_helper.dart';
import 'package:flutter_application_1/methods/api.dart';
import 'package:flutter_application_1/models/monitoring_model.dart';

class MonitoringService {
  // GET /api/monitoring (Ringkasan 1 jenis tanaman utama)
  Future<MonitoringZona?> ringkasanUtama() async {
    final result = await API().getRequest(route: '/monitoring');
    final response = decodeBody(result.body);
    if (result.statusCode == 200 && response is Map) {
      final raw = response['data'];
      if (raw == null) return null;
      if (raw is Map<String, dynamic>) {
        return MonitoringZona.fromJson(raw);
      }
      if (raw is List && raw.isNotEmpty) {
        return MonitoringZona.fromJson(raw.first as Map<String, dynamic>);
      }
      return null;
    }
    throw Exception(parseApiError(response, 'Gagal memuat monitoring'));
  }

  // Kompatibilitas dengan layar lain yang memanggil semuaZona()
  Future<List<MonitoringZona>> semuaZona() async {
    final utama = await ringkasanUtama();
    return utama == null ? [] : [utama];
  }

  // GET /api/zona/{id}/monitoring
  Future<MonitoringZona> satuZona(int zonaId) async {
    final result = await API().getRequest(route: '/zona/$zonaId/monitoring');
    final response = decodeBody(result.body);
    if (result.statusCode == 200 && response is Map) {
      return MonitoringZona.fromJson(response['data'] as Map<String, dynamic>);
    }
    throw Exception(parseApiError(response, 'Gagal memuat status lingkungan'));
  }

  // GET /api/zona/{id}/monitoring/riwayat?jam=24
  Future<List<TitikSensor>> riwayatSensor(int zonaId, {int jam = 24}) async {
    final result = await API()
        .getRequest(route: '/zona/$zonaId/monitoring/riwayat?jam=$jam');
    final response = decodeBody(result.body);
    if (result.statusCode == 200 && response is Map) {
      final list = (response['data'] as List?) ?? [];
      return list
          .map((e) => e as Map<String, dynamic>)
          .where((e) => toDoubleOrNull(e['kelembapan_tanah']) != null)
          .map((e) => TitikSensor(
                kelembapanTanah: toDoubleOrNull(e['kelembapan_tanah'])!,
                waktu: toWaktu(e['created_at']),
              ))
          .toList();
    }
    throw Exception(parseApiError(response, 'Gagal memuat grafik'));
  }
}