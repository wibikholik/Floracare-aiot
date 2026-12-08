<?php

namespace App\Services\Deteksi;

use Illuminate\Support\Facades\Http;
use RuntimeException;

class AnalisisPertumbuhan
{
    private string $model;

    public function __construct(private string $apiKey, string $model)
    {
        $this->apiKey = trim($apiKey);
        $this->model  = preg_replace('#^models/#', '', trim($model)) ?: 'gemini-2.5-flash';

        if ($this->apiKey === '') {
            throw new RuntimeException('GEMINI_API_KEY belum diisi di .env');
        }
    }

    public function nama(): string
    {
        return 'gemini:' . $this->model;
    }

    public function analisis(string $isiFoto, string $mime): array
    {
        $url = "https://generativelanguage.googleapis.com/v1beta/models/{$this->model}:generateContent";

        $prompt = 'Foto ini diambil kamera tetap pada satu tanaman hias. Nilai: '
            . 'luas_area_hijau (persen piksel daun hijau terhadap seluruh frame, 0-100), '
            . 'tinggi_estimasi_cm, jumlah_daun, '
            . 'indikasi_hama (true bila terlihat bintik, bercak, atau serangga yang mencurigakan), '
            . 'dan catatan singkat dalam Bahasa Indonesia.';

        $res = Http::acceptJson()
            ->withHeaders(['x-goog-api-key' => $this->apiKey])
            ->timeout(60)
            ->post($url, [
                'contents' => [[
                    'parts' => [
                        ['text' => $prompt],
                        ['inline_data' => ['mime_type' => $mime, 'data' => base64_encode($isiFoto)]],
                    ],
                ]],
                'generationConfig' => [
                    'temperature'      => 0.2,
                    'responseMimeType' => 'application/json',
                    'responseSchema'   => [
                        'type' => 'OBJECT',
                        'properties' => [
                            'luas_area_hijau'    => ['type' => 'NUMBER'],
                            'tinggi_estimasi_cm' => ['type' => 'NUMBER'],
                            'jumlah_daun'        => ['type' => 'INTEGER'],
                            'indikasi_hama'      => ['type' => 'BOOLEAN'],
                            'catatan'            => ['type' => 'STRING'],
                        ],
                        'required' => ['luas_area_hijau', 'indikasi_hama'],
                    ],
                ],
            ]);

        if ($res->failed()) {
            throw new RuntimeException('Analisis foto gagal: HTTP ' . $res->status(), $res->status());
        }

        $data = json_decode($res->json('candidates.0.content.parts.0.text') ?? '', true);

        if (!is_array($data)) {
            throw new RuntimeException('Format respons AI tidak valid');
        }

        return $data;
    }
}