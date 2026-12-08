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
    Schema::table('perangkat', function (Blueprint $t) {
        $t->enum('jenis', ['sensor', 'kamera'])->default('sensor')->after('kode');
    });
}

public function down(): void
{
    Schema::table('perangkat', function (Blueprint $t) {
        $t->dropColumn('jenis');
    });
}
};
