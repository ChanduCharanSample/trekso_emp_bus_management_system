<?php

namespace Database\Seeders;

use App\Models\Bus;
use Illuminate\Database\Seeder;

class BusSeeder extends Seeder
{
    /**
     * Seed sample buses with different capacities and operational statuses.
     */
    public function run(): void
    {
        $buses = [
            [
                'bus_number' => 'TS-09-FK-1001',
                'bus_name' => 'Trekso Star 40',
                'capacity' => 40,
                'bus_type' => 'AC Seater',
                'status' => 'Active',
            ],
            [
                'bus_number' => 'TS-09-FK-1002',
                'bus_name' => 'Trekso City 35',
                'capacity' => 35,
                'bus_type' => 'Non-AC Seater',
                'status' => 'Active',
            ],
            [
                'bus_number' => 'TS-09-FK-1003',
                'bus_name' => 'Trekso Express 30',
                'capacity' => 30,
                'bus_type' => 'AC Seater',
                'status' => 'Maintenance',
            ],
        ];

        foreach ($buses as $bus) {
            Bus::firstOrCreate(
                ['bus_number' => $bus['bus_number']],
                [
                    'bus_name' => $bus['bus_name'],
                    'capacity' => $bus['capacity'],
                    'bus_type' => $bus['bus_type'],
                    'status' => $bus['status'],
                ],
            );
        }
    }
}
