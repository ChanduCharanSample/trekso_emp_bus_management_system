<?php

namespace Database\Factories;

use App\Models\Employee;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Employee>
 */
class EmployeeFactory extends Factory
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
            'employee_code' => fake()->unique()->numerify('EMP-#####'),
            'department' => fake()->randomElement([
                'Engineering',
                'Finance',
                'Operations',
                'Human Resources',
                'Customer Support',
            ]),
            'designation' => fake()->randomElement([
                'Software Engineer',
                'Accounts Executive',
                'Operations Executive',
                'HR Executive',
                'Support Executive',
            ]),
            'office_location' => fake()->randomElement([
                'Hyderabad HQ',
                'Vijayawada Office',
                'Guntur Office',
                'Bengaluru Office',
            ]),
            'joining_date' => fake()->dateTimeBetween('-5 years', '-1 month')->format('Y-m-d'),
        ];
    }
}
