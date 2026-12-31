<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database in parent-to-child order.
     */
    public function run(): void
    {
        $this->call([
            RoleSeeder::class,
            UserSeeder::class,
            Day09TestAccountSeeder::class,
            EmployeeSeeder::class,
            DriverSeeder::class,
            BusSeeder::class,
            RouteSeeder::class,
            StopSeeder::class,
            TripSeeder::class,
            BookingSeeder::class,
            BoardingRecordSeeder::class,
        ]);
    }
}
