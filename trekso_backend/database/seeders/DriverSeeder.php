<?php

namespace Database\Seeders;

use App\Models\Driver;
use App\Models\User;
use Illuminate\Database\Seeder;

class DriverSeeder extends Seeder
{
    /**
     * Seed synthetic driver profiles linked to seeded users.
     */
    public function run(): void
    {
        $drivers = [
            [
                'email' => 'venkat.rao@trekso.test',
                'driver_code' => 'DRV-0001',
                'license_number' => 'DL-TG-2019-0001',
                'license_expiry' => '2029-12-31',
                'experience_years' => 9,
                'availability_status' => 'Available',
            ],
            [
                'email' => 'srinivas.rao@trekso.test',
                'driver_code' => 'DRV-0002',
                'license_number' => 'DL-AP-2020-0002',
                'license_expiry' => '2030-06-30',
                'experience_years' => 6,
                'availability_status' => 'Available',
            ],
        ];

        foreach ($drivers as $driverData) {
            $user = User::where('email', $driverData['email'])->firstOrFail();

            Driver::firstOrCreate(
                ['user_id' => $user->id],
                [
                    'driver_code' => $driverData['driver_code'],
                    'license_number' => $driverData['license_number'],
                    'license_expiry' => $driverData['license_expiry'],
                    'experience_years' => $driverData['experience_years'],
                    'availability_status' => $driverData['availability_status'],
                ],
            );
        }
    }
}
