<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
   public function up(): void
{
    Schema::create('foto_pertumbuhan', function (Blueprint $t) {
        $t->id();
        $t->foreignId('zona_id')->constrained('zona')->cascadeOnDelete();
        $t->foreignId('perangkat_id')->nullable()->constrained('perangkat')->nullOnDelete();
        $t->string('foto');
        $t->decimal('luas_area_hijau', 5, 2)->nullable();
        $t->decimal('tinggi_estimasi_cm', 6, 2)->nullable();
        $t->unsignedSmallInteger('jumlah_daun')->nullable();
        $t->boolean('indikasi_hama')->default(false);
        $t->text('catatan_ai')->nullable();
        $t->string('provider')->nullable();
        $t->timestamp('diambil_pada')->useCurrent();
        $t->index(['zona_id', 'diambil_pada']);
    });
}

public function down(): void
{
    Schema::dropIfExists('foto_pertumbuhan');
}
};
