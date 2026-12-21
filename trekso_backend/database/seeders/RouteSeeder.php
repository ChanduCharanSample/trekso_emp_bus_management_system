<?php

namespace Database\Seeders;

use App\Models\Route;
use Illuminate\Database\Seeder;

class RouteSeeder extends Seeder
{
    /**
     * Seed sample routes with unique route codes.
     */
    public function run(): void
    {
        $routes = [
            [
                'route_name' => 'Hyderabad to Vijayawada Express',
                'route_code' => 'RT-HYD-VJA',
                'start_location' => 'Hyderabad',
                'end_location' => 'Vijayawada',
                'estimated_duration' => 300,
                'status' => 'Active',
            ],
            [
                'route_name' => 'Vijayawada to Guntur City',
                'route_code' => 'RT-VJA-GNT',
                'start_location' => 'Vijayawada',
                'end_location' => 'Guntur',
                'estimated_duration' => 90,
                'status' => 'Active',
            ],
        ];

        foreach ($routes as $route) {
            Route::firstOrCreate(
                ['route_code' => $route['route_code']],
                [
                    'route_name' => $route['route_name'],
                    'start_location' => $route['start_location'],
                    'end_location' => $route['end_location'],
                    'estimated_duration' => $route['estimated_duration'],
                    'status' => $route['status'],
                ],
            );
        }
    }
}
