<?php

namespace App\Models;

use Database\Factories\RouteFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['route_name', 'route_code', 'start_location', 'end_location', 'description', 'estimated_duration', 'status'])]
class Route extends Model
{
    /** @use HasFactory<RouteFactory> */
    use HasFactory;

    public $timestamps = false;

    /**
     * Stops served by this route through the route_stops junction table.
     */
    public function stops(): BelongsToMany
    {
        return $this->belongsToMany(Stop::class, 'route_stops')
            ->withPivot(['stop_order', 'arrival_time']);
    }

    /**
     * Explicit route_stops junction records for this route.
     */
    public function routeStops(): HasMany
    {
        return $this->hasMany(RouteStop::class);
    }

    /**
     * Trips operated on this route.
     */
    public function trips(): HasMany
    {
        return $this->hasMany(Trip::class);
    }
}
