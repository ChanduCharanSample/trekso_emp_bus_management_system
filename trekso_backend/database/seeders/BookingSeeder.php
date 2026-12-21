<?php

namespace Database\Seeders;

use App\Models\Booking;
use App\Models\Employee;
use App\Models\Route;
use App\Models\Stop;
use App\Models\Trip;
use Illuminate\Database\Seeder;

class BookingSeeder extends Seeder
{
    /**
     * Seed sample employee bookings with valid trips and pickup/drop stops.
     */
    public function run(): void
    {
        $bookings = [
            [
                'employee_code' => 'EMP-0001',
                'route_code' => 'RT-HYD-VJA',
                'departure_time' => '2026-12-20 06:30:00',
                'pickup_stop' => 'Ameerpet Metro Station',
                'drop_stop' => 'Vijayawada Bus Stand',
                'booking_date' => '2026-12-19 09:15:00',
                'status' => 'Completed',
            ],
            [
                'employee_code' => 'EMP-0002',
                'route_code' => 'RT-HYD-VJA',
                'departure_time' => '2026-12-20 06:30:00',
                'pickup_stop' => 'Suryapet Bus Stand',
                'drop_stop' => 'Vijayawada Bus Stand',
                'booking_date' => '2026-12-19 10:00:00',
                'status' => 'Completed',
            ],
            [
                'employee_code' => 'EMP-0003',
                'route_code' => 'RT-HYD-VJA',
                'departure_time' => '2026-12-24 06:30:00',
                'pickup_stop' => 'Ameerpet Metro Station',
                'drop_stop' => 'Vijayawada Bus Stand',
                'booking_date' => '2026-12-20 11:30:00',
                'status' => 'Confirmed',
            ],
            [
                'employee_code' => 'EMP-0004',
                'route_code' => 'RT-VJA-GNT',
                'departure_time' => '2026-12-25 14:00:00',
                'pickup_stop' => 'Benz Circle',
                'drop_stop' => 'Guntur Bus Stand',
                'booking_date' => '2026-12-20 12:45:00',
                'status' => 'Confirmed',
            ],
            [
                'employee_code' => 'EMP-0005',
                'route_code' => 'RT-HYD-VJA',
                'departure_time' => '2026-12-24 06:30:00',
                'pickup_stop' => 'Suryapet Bus Stand',
                'drop_stop' => 'Vijayawada Bus Stand',
                'booking_date' => '2026-12-20 14:10:00',
                'status' => 'Pending',
            ],
        ];

        foreach ($bookings as $bookingData) {
            $employee = Employee::where('employee_code', $bookingData['employee_code'])->firstOrFail();
            $route = Route::where('route_code', $bookingData['route_code'])->firstOrFail();
            $trip = Trip::where('route_id', $route->id)
                ->where('departure_time', $bookingData['departure_time'])
                ->firstOrFail();
            $pickupStop = Stop::where('stop_name', $bookingData['pickup_stop'])->firstOrFail();
            $dropStop = Stop::where('stop_name', $bookingData['drop_stop'])->firstOrFail();

            Booking::firstOrCreate(
                [
                    'employee_id' => $employee->id,
                    'trip_id' => $trip->id,
                ],
                [
                    'pickup_stop_id' => $pickupStop->id,
                    'drop_stop_id' => $dropStop->id,
                    'booking_date' => $bookingData['booking_date'],
                    'status' => $bookingData['status'],
                ],
            );
        }
    }
}
