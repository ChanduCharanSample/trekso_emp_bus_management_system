<?php

namespace App\Models;

use Database\Factories\BoardingRecordFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['booking_id', 'boarded_at', 'dropped_at', 'boarding_stop_id', 'drop_stop_id', 'recorded_by', 'status'])]
class BoardingRecord extends Model
{
    /** @use HasFactory<BoardingRecordFactory> */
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
            'boarded_at' => 'datetime',
            'dropped_at' => 'datetime',
            'created_at' => 'datetime',
        ];
    }

    /**
     * Booking linked one-to-one to this boarding record.
     */
    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }

    /**
     * Stop where the employee actually boarded.
     */
    public function boardingStop(): BelongsTo
    {
        return $this->belongsTo(Stop::class, 'boarding_stop_id');
    }

    /**
     * Stop where the employee was actually dropped off.
     */
    public function dropStop(): BelongsTo
    {
        return $this->belongsTo(Stop::class, 'drop_stop_id');
    }

    /**
     * User who recorded the boarding event.
     */
    public function recordedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'recorded_by');
    }
}
