<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('deteksi_penyakit', function (Blueprint $table) {
            if (!Schema::hasColumn('deteksi_penyakit', 'sumber')) {
                $table->string('sumber', 20)->default('kamera_hp')->after('provider');
            }
        });

        Schema::create('pemantauan_kamera', function (Blueprint $table) {
            $table->id();
            $table->foreignId('zona_id')->constrained('zona')->cascadeOnDelete();
            $table->foreignId('tanaman_id')->nullable()->constrained('tanaman')->nullOnDelete();
            $table->string('foto');
            $table->unsignedInteger('jumlah_daun')->default(0);
            $table->decimal('estimasi_tinggi_persen', 5, 2)->default(0);
            $table->string('kondisi_pertumbuhan', 100)->default('Normal');
            $table->boolean('terdeteksi_hama')->default(false);
            $table->foreignId('deteksi_penyakit_id')->nullable()->constrained('deteksi_penyakit')->nullOnDelete();
            $table->json('raw_roboflow')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pemantauan_kamera');
        Schema::table('deteksi_penyakit', function (Blueprint $table) {
            if (Schema::hasColumn('deteksi_penyakit', 'sumber')) {
                $table->dropColumn('sumber');
            }
        });
    }
};