<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['route_id', 'stop_id', 'stop_order', 'arrival_time', 'is_pickup_point', 'is_drop_point'])]
class RouteStop extends Model
{
    public $timestamps = false;

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'stop_order' => 'integer',
            'is_pickup_point' => 'boolean',
            'is_drop_point' => 'boolean',
        ];
    }

    /**
     * Route that includes this stop.
     */
    public function route(): BelongsTo
    {
        return $this->belongsTo(Route::class);
    }

    /**
     * Stop included in the route.
     */
    public function stop(): BelongsTo
    {
        return $this->belongsTo(Stop::class);
    }
}
