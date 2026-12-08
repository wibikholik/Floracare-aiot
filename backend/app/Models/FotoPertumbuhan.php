<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class FotoPertumbuhan extends Model
{
    protected $table = 'foto_pertumbuhan';

    public $timestamps = false;

    protected $fillable = [
        'zona_id', 'perangkat_id', 'foto', 'luas_area_hijau', 'tinggi_estimasi_cm',
        'jumlah_daun', 'indikasi_hama', 'catatan_ai', 'provider', 'diambil_pada',
    ];

    protected $casts = [
        'luas_area_hijau'    => 'float',
        'tinggi_estimasi_cm' => 'float',
        'indikasi_hama'      => 'boolean',
        'diambil_pada'       => 'datetime',
    ];

    protected $appends = ['foto_url'];

    public function getFotoUrlAttribute(): string
    {
        return asset('storage/' . $this->foto);
    }
}