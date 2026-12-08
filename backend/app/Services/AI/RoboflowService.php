<?php

namespace App\Services\AI;

use Illuminate\Support\Facades\Http;
use RuntimeException;

class RoboflowService
{
    public function analisisFoto(string $binaryImage): array
    {
        $apiKey     = trim((string) config('services.roboflow.key'));
        $modelId    = trim((string) config('services.roboflow.model_id'));
        $confidence = (int) config('services.roboflow.confidence', 50);

        if ($apiKey === '' || $modelId === '') {
            throw new RuntimeException('ROBOFLOW_API_KEY atau ROBOFLOW_MODEL_ID belum diisi di .env');
        }

        $url = "https://detect.roboflow.com/{$modelId}?api_key={$apiKey}&confidence={$confidence}";

        $response = Http::timeout(25)
            ->withBody(base64_encode($binaryImage), 'application/x-www-form-urlencoded')
            ->post($url);

        if (!$response->successful()) {
            throw new RuntimeException('Roboflow gagal: HTTP ' . $response->status());
        }

        $json        = $response->json();
        $predictions = $json['predictions'] ?? [];
        $imgHeight   = (float) ($json['image']['height'] ?? 640);

        $jumlahDaun   = 0;
        $terindikasi  = false;
        $labelMasalah = [];
        $minY         = $imgHeight;
        $maxY         = 0.0;

        foreach ($predictions as $pred) {
            $kelas = strtolower((string) ($pred['class'] ?? ''));
            $y     = (float) ($pred['y'] ?? 0);
            $h     = (float) ($pred['height'] ?? 0);

            if (str_contains($kelas, 'daun') || str_contains($kelas, 'leaf') || str_contains($kelas, 'helthy')) {
                $jumlahDaun++;
                $top    = max(0.0, $y - ($h / 2));
                $bottom = min($imgHeight, $y + ($h / 2));
                if ($top < $minY) $minY = $top;
                if ($bottom > $maxY) $maxY = $bottom;
            }

            if (
                str_contains($kelas, 'hama') ||
                str_contains($kelas, 'pest') ||
                str_contains($kelas, 'bercak') ||
                str_contains($kelas, 'keriting') ||
                str_contains($kelas, 'kuning') ||
                str_contains($kelas, 'desiasid') ||
                str_contains($kelas, 'diseased')
            ) {
                $terindikasi = true;
                $labelMasalah[] = $kelas;
            }
        }

        $tinggiPersen = ($jumlahDaun > 0 && $imgHeight > 0 && $maxY > $minY)
            ? round((($maxY - $minY) / $imgHeight) * 100, 1)
            : 0.0;

        $kondisi = 'Belum terdeteksi';
        if ($jumlahDaun > 0) {
            $kondisi = $terindikasi
                ? 'Perlu Perhatian (' . implode(', ', array_unique($labelMasalah)) . ')'
                : 'Pertumbuhan Baik (' . $jumlahDaun . ' helai daun)';
        }

        return [
            'jumlah_daun'            => $jumlahDaun,
            'estimasi_tinggi_persen' => $tinggiPersen,
            'kondisi_pertumbuhan'    => $kondisi,
            'terdeteksi_hama'        => $terindikasi,
            'label_masalah'          => array_values(array_unique($labelMasalah)),
            'raw'                    => $json,
        ];
    }
}