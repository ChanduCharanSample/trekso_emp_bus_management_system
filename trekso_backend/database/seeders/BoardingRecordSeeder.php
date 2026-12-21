<?php

namespace Database\Seeders;

use App\Models\BoardingRecord;
use App\Models\Booking;
use App\Models\Employee;
use App\Models\Route;
use App\Models\Stop;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Database\Seeder;

class BoardingRecordSeeder extends Seeder
{
    /**
     * Seed sample boarding records for seeded bookings.
     */
    public function run(): void
    {
        $admin = User::where('email', 'admin@trekso.test')->firstOrFail();

        $boardingRecords = [
            [
                'employee_code' => 'EMP-0001',
                'route_code' => 'RT-HYD-VJA',
                'departure_time' => '2026-12-20 06:30:00',
                'boarded_at' => '2026-12-20 06:32:00',
                'dropped_at' => '2026-12-20 11:28:00',
                'boarding_stop' => 'Ameerpet Metro Station',
                'drop_stop' => 'Vijayawada Bus Stand',
                'recorded_by' => $admin->id,
                'status' => 'Completed',
            ],
            [
                'employee_code' => 'EMP-0002',
                'route_code' => 'RT-HYD-VJA',
                'departure_time' => '2026-12-20 06:30:00',
                'boarded_at' => '2026-12-20 08:18:00',
                'dropped_at' => '2026-12-20 11:30:00',
                'boarding_stop' => 'Suryapet Bus Stand',
                'drop_stop' => 'Vijayawada Bus Stand',
                'recorded_by' => $admin->id,
                'status' => 'Completed',
            ],
            [
                'employee_code' => 'EMP-0003',
                'route_code' => 'RT-HYD-VJA',
                'departure_time' => '2026-12-24 06:30:00',
                'boarded_at' => null,
                'dropped_at' => null,
                'boarding_stop' => 'Ameerpet Metro Station',
                'drop_stop' => 'Vijayawada Bus Stand',
                'recorded_by' => null,
                'status' => 'Pending',
            ],
        ];

        foreach ($boardingRecords as $recordData) {
            $employee = Employee::where('employee_code', $recordData['employee_code'])->firstOrFail();
            $route = Route::where('route_code', $recordData['route_code'])->firstOrFail();
            $trip = Trip::where('route_id', $route->id)
                ->where('departure_time', $recordData['departure_time'])
                ->firstOrFail();
            $booking = Booking::where('employee_id', $employee->id)
                ->where('trip_id', $trip->id)
                ->firstOrFail();
            $boardingStop = Stop::where('stop_name', $recordData['boarding_stop'])->firstOrFail();
            $dropStop = Stop::where('stop_name', $recordData['drop_stop'])->firstOrFail();

            BoardingRecord::firstOrCreate(
                ['booking_id' => $booking->id],
                [
                    'boarded_at' => $recordData['boarded_at'],
                    'dropped_at' => $recordData['dropped_at'],
                    'boarding_stop_id' => $boardingStop->id,
                    'drop_stop_id' => $dropStop->id,
                    'recorded_by' => $recordData['recorded_by'],
                    'status' => $recordData['status'],
                ],
            );
        }
    }
}
