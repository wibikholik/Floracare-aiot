<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\DataSensor;
use App\Models\DeteksiPenyakit;
use App\Models\PemantauanKamera;
use App\Models\PerintahPenyiraman;
use App\Models\Tanaman;
use App\Models\Zona;
use Illuminate\Http\Request;

class MonitoringController extends Controller
{
    // GET /api/monitoring : ringkasan terpadu 1 jenis tanaman (1-3 pot), status siram otomatis, kamera ESP32, & alert hama
    public function ringkasan(Request $request)
    {
        $zona = Zona::with(['pengaturanOtomasi', 'tanaman.kategori', 'sampelSensor'])
            ->orderBy('id')
            ->first();

        if (!$zona) {
            return response()->json([
                'status'  => 200,
                'message' => 'Belum ada data lingkungan',
                'data'    => null,
            ], 200);
        }

        return response()->json([
            'status'  => 200,
            'message' => 'Ringkasan monitoring tanaman',
            'data'    => $this->bentuk($zona, $request->user()?->id),
        ], 200);
    }

    // GET /api/zona/{zona}/monitoring
    public function terbaru(Request $request, Zona $zona)
    {
        $zona->load(['pengaturanOtomasi', 'tanaman.kategori', 'sampelSensor']);

        return response()->json([
            'status'  => 200,
            'message' => 'Monitoring lingkungan',
            'data'    => $this->bentuk($zona, $request->user()?->id),
        ], 200);
    }

    // GET /api/zona/{zona}/monitoring/riwayat?jam=24
    public function riwayat(Request $request, Zona $zona)
    {
        $jam = min(max((int) $request->query('jam', 24), 1), 72);

        $data = DataSensor::where('zona_id', $zona->id)
            ->where('created_at', '>=', now()->subHours($jam))
            ->orderBy('created_at')
            ->get(['kelembapan_tanah', 'suhu', 'kelembapan_udara', 'ph_tanah', 'created_at']);

        if ($data->count() > 200) {
            $langkah = (int) ceil($data->count() / 200);
            $data = $data->values()->filter(fn ($_, $i) => $i % $langkah === 0)->values();
        }

        return response()->json([
            'status'  => 200,
            'message' => 'Riwayat sensor',
            'data'    => $data,
        ], 200);
    }

    private function bentuk(Zona $zona, ?int $userId = null): array
    {
        $sensor = DataSensor::with('sampel.sampelSensor')
            ->where('zona_id', $zona->id)
            ->latest('id')
            ->first();

        $p       = $zona->pengaturanOtomasi;
        $offline = !$sensor || !$sensor->created_at || $sensor->created_at->lt(now()->subMinutes(10));

        $sampelTerbaru = $sensor?->sampel ?? collect();
        $nilaiSampel   = $sampelTerbaru->pluck('kelembapan_tanah')->filter(fn ($v) => $v !== null);
        $minimumSampel = $nilaiSampel->min();
        $rataSampel    = $nilaiSampel->count() ? $nilaiSampel->avg() : $sensor?->kelembapan_tanah;

        $status = 'normal';
        if ($offline) {
            $status = 'offline';
        } elseif ($p && $minimumSampel !== null && $minimumSampel < $p->batas_kelembapan_min) {
            $status = 'kering';
        } elseif ($p && $rataSampel !== null && $rataSampel > $p->batas_kelembapan_maks) {
            $status = 'basah';
        }

        $semuaTanaman = Tanaman::with('kategori')
            ->when($userId, fn ($q) => $q->where('user_id', $userId))
            ->orderBy('id')
            ->take(3)
            ->get();

        $jenisUtama = $semuaTanaman->first()?->jenis
            ?? $semuaTanaman->first()?->nama
            ?? 'Tanaman Hias';

        $tanamanList = $semuaTanaman->map(fn ($t) => [
            'id'       => $t->id,
            'nama'     => $t->nama,
            'jenis'    => $t->jenis,
            'kategori' => $t->kategori?->nama,
        ])->values();

        $samples = $sampelTerbaru->take(3)->map(fn ($d) => [
            'sampel_sensor_id' => $d->sampel_sensor_id,
            'nomor'            => $d->sampelSensor?->nomor,
            'nama'             => $d->sampelSensor?->nama ?? ('Pot ' . ($d->sampelSensor?->nomor ?? '')),
            'kelembapan_tanah' => $d->kelembapan_tanah,
            'ph_tanah'         => $d->ph_tanah,
        ])->values();

        $aktif = PerintahPenyiraman::where('zona_id', $zona->id)
            ->aktif()
            ->latest('id')
            ->first(['id', 'sumber', 'status', 'durasi_detik', 'campur_pupuk']);

        $siramOtomatisTerakhir = PerintahPenyiraman::where('zona_id', $zona->id)
            ->where('sumber', '!=', 'manual')
            ->where('status', 'selesai')
            ->latest('id')
            ->first(['id', 'sumber', 'durasi_detik', 'updated_at']);

        $sudahSiramOtomatisHariIni = $siramOtomatisTerakhir
            && $siramOtomatisTerakhir->updated_at?->isToday();

        $kameraTerbaru = PemantauanKamera::where('zona_id', $zona->id)
            ->latest('id')
            ->first();

        $alertHama = DeteksiPenyakit::where('sumber', 'esp32_cam')
            ->where('sudah_ditangani', false)
            ->whereIn('status_kondisi', ['sakit', 'terindikasi_hama'])
            ->latest('id')
            ->first();

        return [
            'zona_id'          => $zona->id,
            'jenis_tanaman'    => $jenisUtama,
            'tanaman'          => $tanamanList,
            'jumlah_tanaman'   => $tanamanList->count(),
            'status'           => $status,
            'sensor'           => $sensor ? [
                'suhu'             => $sensor->suhu,
                'kelembapan_udara' => $sensor->kelembapan_udara,
                'kelembapan_tanah' => $sensor->kelembapan_tanah,
                'ph_tanah'         => $sensor->ph_tanah,
                'waktu'            => $sensor->created_at,
            ] : null,
            'sampel'           => $samples,
            'penyiraman_otomatis' => [
                'aktif'                 => (bool) $p?->otomatis_aktif,
                'sudah_jalan_hari_ini'  => (bool) $sudahSiramOtomatisHariIni,
                'waktu_terakhir'        => $siramOtomatisTerakhir?->updated_at,
                'durasi_terakhir_detik' => $siramOtomatisTerakhir?->durasi_detik,
                'batas_kelembapan_min'  => $p?->batas_kelembapan_min,
                'batas_kelembapan_maks' => $p?->batas_kelembapan_maks,
                'durasi_detik'          => $p?->durasi_detik,
                'jeda_menit'            => $p?->jeda_menit,
            ],
            'perintah_aktif'   => $aktif,
            'kamera_esp32'     => $kameraTerbaru ? [
                'id'                     => $kameraTerbaru->id,
                'foto_url'               => $kameraTerbaru->foto_url,
                'jumlah_daun'            => $kameraTerbaru->jumlah_daun,
                'estimasi_tinggi_persen' => $kameraTerbaru->estimasi_tinggi_persen,
                'kondisi_pertumbuhan'    => $kameraTerbaru->kondisi_pertumbuhan,
                'terdeteksi_hama'        => $kameraTerbaru->terdeteksi_hama,
                'waktu'                  => $kameraTerbaru->created_at,
            ] : null,
            'alert_hama'       => $alertHama,
        ];
    }
}