<?php

namespace Database\Factories;

use App\Models\Driver;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Driver>
 */
class DriverFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'driver_code' => fake()->unique()->numerify('DRV-#####'),
            'license_number' => fake()->unique()->numerify('DL-##########'),
            'license_expiry' => fake()->dateTimeBetween('+6 months', '+5 years')->format('Y-m-d'),
            'experience_years' => fake()->numberBetween(1, 20),
            'availability_status' => fake()->randomElement(['Available', 'On Trip', 'Leave']),
        ];
    }
}
