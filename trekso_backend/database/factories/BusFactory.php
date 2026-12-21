<?php

namespace Database\Factories;

use App\Models\Bus;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Bus>
 */
class BusFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'bus_number' => strtoupper(fake()->unique()->bothify('TS-##-??-####')),
            'bus_name' => fake()->randomElement([
                'Trekso Star',
                'Trekso City',
                'Trekso Express',
                'Trekso Comfort',
            ]).' '.fake()->numberBetween(1, 99),
            'capacity' => fake()->randomElement([30, 35, 40, 45, 50]),
            'bus_type' => fake()->randomElement(['AC Seater', 'Non-AC Seater', 'AC Sleeper']),
            'status' => fake()->randomElement(['Active', 'Active', 'Active', 'Maintenance']),
        ];
    }
}
