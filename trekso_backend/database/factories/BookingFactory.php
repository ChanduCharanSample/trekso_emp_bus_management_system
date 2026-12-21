<?php

namespace Database\Factories;

use App\Models\Booking;
use App\Models\Employee;
use App\Models\Stop;
use App\Models\Trip;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Booking>
 */
class BookingFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'employee_id' => Employee::factory(),
            'trip_id' => Trip::factory(),
            'pickup_stop_id' => Stop::factory(),
            'drop_stop_id' => Stop::factory(),
            'booking_date' => fake()->dateTimeBetween('-3 days', 'now'),
            'status' => fake()->randomElement(['Pending', 'Confirmed', 'Confirmed', 'Cancelled']),
        ];
    }
}
