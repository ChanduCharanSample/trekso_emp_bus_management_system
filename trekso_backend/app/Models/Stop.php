<?php

namespace App\Models;

use Database\Factories\StopFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['stop_name', 'address', 'latitude', 'longitude', 'status'])]
class Stop extends Model
{
    /** @use HasFactory<StopFactory> */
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
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
        ];
    }

    /**
     * Routes that include this stop through the route_stops junction table.
     */
    public function routes(): BelongsToMany
    {
        return $this->belongsToMany(Route::class, 'route_stops')
            ->withPivot(['stop_order', 'arrival_time']);
    }

    /**
     * Explicit route_stops junction records for this stop.
     */
    public function routeStops(): HasMany
    {
        return $this->hasMany(RouteStop::class);
    }

    /**
     * Bookings where this stop is the pickup point.
     */
    public function pickupBookings(): HasMany
    {
        return $this->hasMany(Booking::class, 'pickup_stop_id');
    }

    /**
     * Bookings where this stop is the drop-off point.
     */
    public function dropBookings(): HasMany
    {
        return $this->hasMany(Booking::class, 'drop_stop_id');
    }

    /**
     * Boarding records where this stop is the boarding point.
     */
    public function boardingRecords(): HasMany
    {
        return $this->hasMany(BoardingRecord::class, 'boarding_stop_id');
    }

    /**
     * Boarding records where this stop is the drop-off point.
     */
    public function dropBoardingRecords(): HasMany
    {
        return $this->hasMany(BoardingRecord::class, 'drop_stop_id');
    }
}
