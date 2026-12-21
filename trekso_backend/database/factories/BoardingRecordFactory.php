<?php

namespace Database\Factories;

use App\Models\BoardingRecord;
use App\Models\Booking;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<BoardingRecord>
 */
class BoardingRecordFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        $boardedAt = fake()->dateTimeBetween('-2 days', '-1 hour');

        return [
            'booking_id' => Booking::factory(),
            'boarded_at' => $boardedAt,
            'dropped_at' => (clone $boardedAt)->modify('+45 minutes'),
            'boarding_stop_id' => fn (array $attributes) => Booking::findOrFail($attributes['booking_id'])->pickup_stop_id,
            'drop_stop_id' => fn (array $attributes) => Booking::findOrFail($attributes['booking_id'])->drop_stop_id,
            'recorded_by' => User::factory(),
            'status' => 'Completed',
        ];
    }
}
