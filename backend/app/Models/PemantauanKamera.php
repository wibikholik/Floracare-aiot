<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PemantauanKamera extends Model
{
    protected $table = 'pemantauan_kamera';

    protected $fillable = [
        'zona_id',
        'tanaman_id',
        'foto',
        'jumlah_daun',
        'estimasi_tinggi_persen',
        'kondisi_pertumbuhan',
        'terdeteksi_hama',
        'deteksi_penyakit_id',
        'raw_roboflow',
    ];

    protected $casts = [
        'jumlah_daun'            => 'integer',
        'estimasi_tinggi_persen' => 'float',
        'terdeteksi_hama'        => 'boolean',
        'raw_roboflow'           => 'array',
    ];

    protected $appends = ['foto_url'];

    public function getFotoUrlAttribute(): string
    {
        return asset('storage/' . $this->foto);
    }

    public function deteksiPenyakit(): BelongsTo
    {
        return $this->belongsTo(DeteksiPenyakit::class, 'deteksi_penyakit_id');
    }
}