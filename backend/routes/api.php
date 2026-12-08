<?php

use App\Http\Controllers\Api\DeteksiPenyakitController;
use App\Http\Controllers\Api\KategoriController;
use App\Http\Controllers\Api\TanamanController;
use App\Http\Controllers\Api\SampelSensorController;
use App\Http\Controllers\Api\ZonaController;
use App\Http\Controllers\AuthController;
use Illuminate\Http\Request;
use App\Http\Controllers\Api\MonitoringController;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\JadwalController;
use App\Http\Controllers\Api\PenyiramanController;
use App\Http\Controllers\Api\PerangkatApiController;
use App\Http\Middleware\AuthPerangkat;

// ======================================================
// RUTE PUBLIK (TANPA TOKEN)
// ======================================================

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);


// ======================================================
// RUTE YANG WAJIB MENGGUNAKAN TOKEN SANCTUM
// ======================================================

Route::middleware('auth:sanctum')->group(function () {

    // Cek sesi aktif
    Route::get('/user', function (Request $request) {
        return response()->json([
            'status' => 200,
            'user'  => $request->user(),
        ], 200);
    });

    // Logout
    Route::post('/logout', [AuthController::class, 'logout']);


    // ==================================================
    // CRUD KATEGORI, ZONA, TANAMAN, DAN SAMPEL SENSOR
    // ==================================================

    Route::apiResource('kategori', KategoriController::class);
    Route::apiResource('zona', ZonaController::class);
    Route::apiResource('tanaman', TanamanController::class);
    Route::apiResource('sampel-sensor', SampelSensorController::class);


    // ==================================================
    // DETEKSI PENYAKIT / HAMA
    // ==================================================

    // POST deteksi penyakit (maksimal 10 kali per menit)
    Route::post('deteksi-penyakit', [DeteksiPenyakitController::class, 'store'])
        ->middleware('throttle:10,1');

    // CRUD riwayat deteksi selain store
    Route::apiResource('deteksi-penyakit', DeteksiPenyakitController::class)
        ->except(['store']);


    // ==================================================
    // MONITORING LINGKUNGAN
    // ==================================================

    // Ringkasan monitoring seluruh zona
    Route::get('monitoring', [MonitoringController::class, 'ringkasan']);


    // ==================================================
    // MONITORING DAN KONTROL PER ZONA
    // ==================================================

    Route::prefix('zona/{zona}')->group(function () {

        // Monitoring
        Route::get('monitoring', [MonitoringController::class, 'terbaru']);
        Route::get('monitoring/riwayat', [MonitoringController::class, 'riwayat']);

        // Penyiraman manual dan otomasi
        Route::post('siram', [PenyiramanController::class, 'siram']);
        Route::get('otomasi', [PenyiramanController::class, 'otomasi']);
        Route::put('otomasi', [PenyiramanController::class, 'ubahOtomasi']);

        // Riwayat penyiraman
        Route::get('riwayat-penyiraman', [PenyiramanController::class, 'riwayat']);

        // Jadwal penyiraman
        Route::apiResource('jadwal', JadwalController::class)
            ->except(['show']);
    });


    // ==================================================
    // PEMBATALAN PERINTAH
    // ==================================================

    Route::post('perintah/{perintah}/batal', [PenyiramanController::class, 'batal']);


    // ==================================================
    // API PERANGKAT ESP32
    // AUTENTIKASI MENGGUNAKAN X-DEVICE-TOKEN
    // ==================================================

   Route::middleware([AuthPerangkat::class, 'throttle:120,1'])
        ->prefix('perangkat')
        ->group(function () {
            Route::post('data-sensor', [PerangkatApiController::class, 'kirimData']);
            Route::post('upload-foto', [PerangkatApiController::class, 'uploadFoto']);
            Route::get('perintah', [PerangkatApiController::class, 'ambilPerintah']);
            Route::post('perintah/{perintah}/selesai', [PerangkatApiController::class, 'selesai']);
        });

});