<?php

namespace App\Models;

use Database\Factories\BookingFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;

#[Fillable(['employee_id', 'trip_id', 'pickup_stop_id', 'drop_stop_id', 'booking_date', 'status'])]
class Booking extends Model
{
    /** @use HasFactory<BookingFactory> */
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
            'booking_date' => 'datetime',
            'created_at' => 'datetime',
        ];
    }

    /**
     * Employee who made this booking.
     */
    public function employee(): BelongsTo
    {
        return $this->belongsTo(Employee::class);
    }

    /**
     * Trip this booking is for.
     */
    public function trip(): BelongsTo
    {
        return $this->belongsTo(Trip::class);
    }

    /**
     * Stop where the employee boards.
     */
    public function pickupStop(): BelongsTo
    {
        return $this->belongsTo(Stop::class, 'pickup_stop_id');
    }

    /**
     * Stop where the employee is dropped off.
     */
    public function dropStop(): BelongsTo
    {
        return $this->belongsTo(Stop::class, 'drop_stop_id');
    }

    /**
     * Boarding record linked one-to-one to this booking.
     */
    public function boardingRecord(): HasOne
    {
        return $this->hasOne(BoardingRecord::class);
    }
}
