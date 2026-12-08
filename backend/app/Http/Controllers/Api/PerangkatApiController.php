<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\DataSensor;
use App\Models\DeteksiPenyakit;
use App\Models\PemantauanKamera;
use App\Models\PerintahPenyiraman;
use App\Models\SampelSensor;
use App\Models\Tanaman;
use App\Models\User;
use App\Services\AI\RoboflowService;
use App\Services\Deteksi\GeminiDetector;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Storage;

class PerangkatApiController extends Controller
{
    // POST /api/perangkat/data-sensor
    public function kirimData(Request $request)
    {
        $perangkat = $request->attributes->get('perangkat');

        $data = $request->validate([
            'suhu' => 'nullable|numeric|between:-20,80',
            'kelembapan_udara' => 'nullable|numeric|between:0,100',
            'kelembapan_tanah' => 'nullable|numeric|between:0,100',
            'ph_tanah' => 'nullable|numeric|between:0,14',
            'samples' => 'nullable|array|min:1|max:8',
            'samples.*.nomor' => 'required_with:samples|integer|between:1,8|distinct',
            'samples.*.kelembapan_tanah' => 'required_with:samples|numeric|between:0,100',
            'samples.*.ph_tanah' => 'nullable|numeric|between:0,14',
        ]);

        DB::transaction(function () use ($data, $perangkat) {
            $samples = $data['samples'] ?? [];
            $kelembapan = isset($data['kelembapan_tanah']) ? (float) $data['kelembapan_tanah'] : null;
            $ph = isset($data['ph_tanah']) ? (float) $data['ph_tanah'] : null;

            if (!empty($samples)) {
                $kelembapan = array_sum(array_map(fn ($s) => (float) $s['kelembapan_tanah'], $samples)) / count($samples);
                $nilaiPh = array_filter(array_map(fn ($s) => isset($s['ph_tanah']) ? (float) $s['ph_tanah'] : null, $samples), fn ($v) => $v !== null);
                $ph = count($nilaiPh) ? array_sum($nilaiPh) / count($nilaiPh) : null;
            }

            $sensor = DataSensor::create([
                'zona_id' => $perangkat->zona_id,
                'suhu' => $data['suhu'] ?? null,
                'kelembapan_udara' => $data['kelembapan_udara'] ?? null,
                'kelembapan_tanah' => $kelembapan,
                'ph_tanah' => $ph,
            ]);

            foreach ($samples as $sample) {
                $sampelSensor = SampelSensor::firstOrCreate(
                    ['zona_id' => $perangkat->zona_id, 'nomor' => $sample['nomor']],
                    ['nama' => 'Tanaman ' . $sample['nomor']]
                );

                $sensor->sampel()->create([
                    'sampel_sensor_id' => $sampelSensor->id,
                    'kelembapan_tanah' => $sample['kelembapan_tanah'],
                    'ph_tanah' => $sample['ph_tanah'] ?? null,
                ]);
            }
        });

        return response()->json(['status' => 201, 'message' => 'Data sensor berhasil disimpan'], 201);
    }

    // POST /api/perangkat/upload-foto (Dipanggil ESP32-CAM)
    public function uploadFoto(Request $request, RoboflowService $roboflow, GeminiDetector $gemini)
    {
        $perangkat = $request->attributes->get('perangkat');

        $request->validate([
            'foto'       => 'required|image|mimes:jpg,jpeg,png|max:5120',
            'tanaman_id' => 'nullable|exists:tanaman,id',
        ]);

        $file     = $request->file('foto');
        $binary   = file_get_contents($file->getRealPath());
        $mimeType = $file->getMimeType() ?: 'image/jpeg';
        $path     = $file->store('esp32_cam', 'public');

        $tanaman = $request->tanaman_id
            ? Tanaman::find($request->tanaman_id)
            : Tanaman::where('zona_id', $perangkat->zona_id)->first();

        $hasilRf = [
            'jumlah_daun'            => 0,
            'estimasi_tinggi_persen' => 0,
            'kondisi_pertumbuhan'    => 'Menunggu analisis',
            'terdeteksi_hama'        => false,
            'raw'                    => null,
        ];

        try {
            $hasilRf = $roboflow->analisisFoto($binary);
        } catch (\Throwable $e) {
            Log::warning('Roboflow gagal saat upload ESP32-CAM: ' . $e->getMessage());
        }

        $deteksiHamaId = null;
        if ($hasilRf['terdeteksi_hama']) {
            try {
                $pathDeteksi = 'deteksi/' . basename($path);
                Storage::disk('public')->copy($path, $pathDeteksi);

                $analisisGemini = $gemini->analisis($binary, $mimeType, $tanaman?->nama);
                $userId = $tanaman?->user_id ?? User::first()?->id;

                $statusKondisi = $analisisGemini->statusKondisi === 'sehat'
                    ? 'terindikasi_hama'
                    : $analisisGemini->statusKondisi;

                $deteksi = DeteksiPenyakit::create([
                    'user_id'                 => $userId,
                    'tanaman_id'              => $tanaman?->id,
                    'nama_tanaman_terdeteksi' => $analisisGemini->namaTanaman ?? $tanaman?->nama,
                    'foto'                    => $pathDeteksi,
                    'hasil_klasifikasi'       => $analisisGemini->hasilKlasifikasi ?? 'Indikasi Hama (ESP32-CAM)',
                    'jenis_masalah'           => $analisisGemini->jenisMasalah ?? 'hama',
                    'tingkat_keyakinan'       => $analisisGemini->tingkatKeyakinan ?? 80,
                    'status_kondisi'          => $statusKondisi,
                    'saran_penanganan'        => $analisisGemini->saranPenanganan ?? 'Periksa tanaman lebih dekat menggunakan kamera HP.',
                    'sudah_ditangani'         => false,
                    'provider'                => 'roboflow+gemini',
                    'sumber'                  => 'esp32_cam',
                ]);

                $deteksiHamaId = $deteksi->id;
            } catch (\Throwable $e) {
                Log::error('Gemini gagal pada alert ESP32-CAM: ' . $e->getMessage());
            }
        }

        $pantau = PemantauanKamera::create([
            'zona_id'                => $perangkat->zona_id,
            'tanaman_id'             => $tanaman?->id,
            'foto'                   => $path,
            'jumlah_daun'            => $hasilRf['jumlah_daun'],
            'estimasi_tinggi_persen' => $hasilRf['estimasi_tinggi_persen'],
            'kondisi_pertumbuhan'    => $hasilRf['kondisi_pertumbuhan'],
            'terdeteksi_hama'        => $hasilRf['terdeteksi_hama'],
            'deteksi_penyakit_id'    => $deteksiHamaId,
            'raw_roboflow'           => $hasilRf['raw'],
        ]);

        return response()->json([
            'status'  => 201,
            'message' => 'Foto ESP32-CAM berhasil diproses',
            'data'    => $pantau->load('deteksiPenyakit'),
        ], 201);
    }

    // GET /api/perangkat/perintah
    public function ambilPerintah(Request $request)
    {
        $perangkat = $request->attributes->get('perangkat');

        $perintah = DB::transaction(function () use ($perangkat) {
            $p = PerintahPenyiraman::where('zona_id', $perangkat->zona_id)
                ->where('status', PerintahPenyiraman::PENDING)
                ->oldest('id')
                ->lockForUpdate()
                ->first();

            $p?->update([
                'status' => PerintahPenyiraman::DIKIRIM,
                'dikirim_pada' => now(),
            ]);

            return $p;
        });

        return response()->json([
            'status' => 200,
            'message' => $perintah ? 'Ada perintah' : 'Tidak ada perintah',
            'data' => $perintah ? [
                'id' => $perintah->id,
                'durasi_detik' => $perintah->durasi_detik,
                'campur_pupuk' => $perintah->campur_pupuk,
            ] : null,
        ], 200);
    }

    // POST /api/perangkat/perintah/{perintah}/selesai
    public function selesai(Request $request, PerintahPenyiraman $perintah)
    {
        $perangkat = $request->attributes->get('perangkat');
        abort_unless((int) $perintah->zona_id === (int) $perangkat->zona_id, 403);

        if ($perintah->status !== PerintahPenyiraman::DIKIRIM) {
            return response()->json(['status' => 409, 'message' => 'Perintah tidak dalam status dikirim'], 409);
        }

        $data = $request->validate([
            'berhasil' => 'required|boolean',
            'catatan' => 'nullable|string|max:255',
        ]);

        $perintah->selesaikan($data['berhasil'], $data['catatan'] ?? null);

        return response()->json(['status' => 200, 'message' => 'Perintah diselesaikan'], 200);
    }
}