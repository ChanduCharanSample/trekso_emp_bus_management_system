<?php

namespace App\Models;

use Database\Factories\BusFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['bus_number', 'bus_name', 'capacity', 'bus_type', 'status'])]
class Bus extends Model
{
    /** @use HasFactory<BusFactory> */
    use HasFactory;

    public $timestamps = false;

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'created_at' => 'datetime',
        ];
    }

    /**
     * Trips assigned to this bus.
     */
    public function trips(): HasMany
    {
        return $this->hasMany(Trip::class);
    }
}
