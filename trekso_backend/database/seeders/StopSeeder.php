<?php

namespace Database\Seeders;

use App\Models\Route;
use App\Models\RouteStop;
use App\Models\Stop;
use Illuminate\Database\Seeder;

class StopSeeder extends Seeder
{
    /**
     * Seed sample stops and attach them to routes in stop order.
     */
    public function run(): void
    {
        $stops = [
            [
                'stop_name' => 'Ameerpet Metro Station',
                'address' => 'Ameerpet, Hyderabad, Telangana',
                'latitude' => 17.4374000,
                'longitude' => 78.4483000,
                'status' => 'Active',
            ],
            [
                'stop_name' => 'Suryapet Bus Stand',
                'address' => 'Bus Stand Road, Suryapet, Telangana',
                'latitude' => 17.1405000,
                'longitude' => 79.6209000,
                'status' => 'Active',
            ],
            [
                'stop_name' => 'Vijayawada Bus Stand',
                'address' => 'Pandit Nehru Bus Station, Vijayawada, Andhra Pradesh',
                'latitude' => 16.5187000,
                'longitude' => 80.6183000,
                'status' => 'Active',
            ],
            [
                'stop_name' => 'Benz Circle',
                'address' => 'Benz Circle, Vijayawada, Andhra Pradesh',
                'latitude' => 16.4967000,
                'longitude' => 80.6480000,
                'status' => 'Active',
            ],
            [
                'stop_name' => 'Guntur Bus Stand',
                'address' => 'NTR Bus Station, Guntur, Andhra Pradesh',
                'latitude' => 16.3008000,
                'longitude' => 80.4428000,
                'status' => 'Active',
            ],
        ];

        $seededStops = [];

        foreach ($stops as $stopData) {
            $seededStops[$stopData['stop_name']] = Stop::firstOrCreate(
                ['stop_name' => $stopData['stop_name']],
                [
                    'address' => $stopData['address'],
                    'latitude' => $stopData['latitude'],
                    'longitude' => $stopData['longitude'],
                    'status' => $stopData['status'],
                ],
            );
        }

        $routeStops = [
            'RT-HYD-VJA' => [
                ['stop' => 'Ameerpet Metro Station', 'stop_order' => 1, 'arrival_time' => '06:30:00'],
                ['stop' => 'Suryapet Bus Stand', 'stop_order' => 2, 'arrival_time' => '08:15:00'],
                ['stop' => 'Vijayawada Bus Stand', 'stop_order' => 3, 'arrival_time' => '11:30:00'],
            ],
            'RT-VJA-GNT' => [
                ['stop' => 'Vijayawada Bus Stand', 'stop_order' => 1, 'arrival_time' => '14:00:00'],
                ['stop' => 'Benz Circle', 'stop_order' => 2, 'arrival_time' => '14:20:00'],
                ['stop' => 'Guntur Bus Stand', 'stop_order' => 3, 'arrival_time' => '15:30:00'],
            ],
        ];

        foreach ($routeStops as $routeCode => $stopsInOrder) {
            $route = Route::where('route_code', $routeCode)->firstOrFail();

            foreach ($stopsInOrder as $routeStop) {
                RouteStop::updateOrCreate(
                    [
                        'route_id' => $route->id,
                        'stop_order' => $routeStop['stop_order'],
                    ],
                    [
                        'stop_id' => $seededStops[$routeStop['stop']]->id,
                        'arrival_time' => $routeStop['arrival_time'],
                    ],
                );
            }
        }
    }
}
