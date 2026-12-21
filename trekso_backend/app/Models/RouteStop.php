<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['route_id', 'stop_id', 'stop_order', 'arrival_time'])]
class RouteStop extends Model
{
    public $timestamps = false;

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
