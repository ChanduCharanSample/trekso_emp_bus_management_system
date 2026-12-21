<?php

namespace Database\Factories;

use App\Models\Bus;
use App\Models\Driver;
use App\Models\Route;
use App\Models\Trip;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Trip>
 */
class TripFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        $departureTime = fake()->dateTimeBetween('+1 day', '+14 days');
        $arrivalTime = (clone $departureTime)->modify('+'.fake()->numberBetween(1, 4).' hours');

        return [
            'route_id' => Route::factory(),
            'bus_id' => Bus::factory(),
            'driver_id' => Driver::factory(),
            'trip_date' => $departureTime->format('Y-m-d'),
            'departure_time' => $departureTime,
            'arrival_time' => $arrivalTime,
            'status' => fake()->randomElement(['Scheduled', 'Scheduled', 'In Progress', 'Cancelled']),
        ];
    }
}
