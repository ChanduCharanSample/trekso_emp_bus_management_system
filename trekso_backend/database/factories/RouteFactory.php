<?php

namespace Database\Factories;

use App\Models\Route;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Route>
 */
class RouteFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        $startLocation = fake()->city();
        $endLocation = fake()->city();

        return [
            'route_name' => $startLocation.' to '.$endLocation.' Express',
            'route_code' => strtoupper(fake()->unique()->bothify('RT-???-###')),
            'start_location' => $startLocation,
            'end_location' => $endLocation,
            'estimated_duration' => fake()->numberBetween(45, 360),
            'status' => 'Active',
        ];
    }
}
