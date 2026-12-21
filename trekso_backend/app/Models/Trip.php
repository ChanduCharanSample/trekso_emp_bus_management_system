<?php

namespace App\Models;

use Database\Factories\TripFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['route_id', 'bus_id', 'driver_id', 'trip_date', 'departure_time', 'arrival_time', 'status'])]
class Trip extends Model
{
    /** @use HasFactory<TripFactory> */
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
            'trip_date' => 'date',
            'departure_time' => 'datetime',
            'arrival_time' => 'datetime',
            'created_at' => 'datetime',
        ];
    }

    /**
     * Route followed by this trip.
     */
    public function route(): BelongsTo
    {
        return $this->belongsTo(Route::class);
    }

    /**
     * Bus assigned to this trip.
     */
    public function bus(): BelongsTo
    {
        return $this->belongsTo(Bus::class);
    }

    /**
     * Driver assigned to this trip.
     */
    public function driver(): BelongsTo
    {
        return $this->belongsTo(Driver::class);
    }

    /**
     * Bookings made for this trip.
     */
    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }
}
