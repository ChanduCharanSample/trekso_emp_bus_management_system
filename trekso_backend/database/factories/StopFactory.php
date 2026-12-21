<?php

namespace Database\Factories;

use App\Models\Stop;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Stop>
 */
class StopFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'stop_name' => fake()->unique()->streetName().' Bus Stop',
            'address' => fake()->address(),
            'latitude' => fake()->latitude(16.0, 18.5),
            'longitude' => fake()->longitude(77.5, 80.5),
            'status' => 'Active',
        ];
    }
}
