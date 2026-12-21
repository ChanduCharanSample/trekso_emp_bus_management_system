<?php

namespace Database\Seeders;

use App\Models\Bus;
use App\Models\Driver;
use App\Models\Route;
use App\Models\Trip;
use Illuminate\Database\Seeder;

class TripSeeder extends Seeder
{
    /**
     * Seed sample trips linked to valid routes, buses and drivers.
     */
    public function run(): void
    {
        $trips = [
            [
                'route_code' => 'RT-HYD-VJA',
                'bus_number' => 'TS-09-FK-1001',
                'driver_code' => 'DRV-0001',
                'trip_date' => '2026-12-20',
                'departure_time' => '2026-12-20 06:30:00',
                'arrival_time' => '2026-12-20 11:30:00',
                'status' => 'Completed',
            ],
            [
                'route_code' => 'RT-HYD-VJA',
                'bus_number' => 'TS-09-FK-1002',
                'driver_code' => 'DRV-0002',
                'trip_date' => '2026-12-24',
                'departure_time' => '2026-12-24 06:30:00',
                'arrival_time' => '2026-12-24 11:30:00',
                'status' => 'Scheduled',
            ],
            [
                'route_code' => 'RT-VJA-GNT',
                'bus_number' => 'TS-09-FK-1001',
                'driver_code' => 'DRV-0001',
                'trip_date' => '2026-12-25',
                'departure_time' => '2026-12-25 14:00:00',
                'arrival_time' => '2026-12-25 15:30:00',
                'status' => 'Scheduled',
            ],
        ];

        foreach ($trips as $tripData) {
            $route = Route::where('route_code', $tripData['route_code'])->firstOrFail();
            $bus = Bus::where('bus_number', $tripData['bus_number'])->firstOrFail();
            $driver = Driver::where('driver_code', $tripData['driver_code'])->firstOrFail();

            Trip::firstOrCreate(
                [
                    'route_id' => $route->id,
                    'bus_id' => $bus->id,
                    'driver_id' => $driver->id,
                    'departure_time' => $tripData['departure_time'],
                ],
                [
                    'trip_date' => $tripData['trip_date'],
                    'arrival_time' => $tripData['arrival_time'],
                    'status' => $tripData['status'],
                ],
            );
        }
    }
}
