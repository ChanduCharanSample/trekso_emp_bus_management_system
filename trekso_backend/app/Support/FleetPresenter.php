<?php

namespace App\Support;

use App\Models\Bus;
use App\Models\Driver;

class FleetPresenter
{
    /**
     * Build the admin bus payload including current assigned driver details.
     *
     * @return array<string, mixed>
     */
    public static function bus(Bus $bus): array
    {
        $bus->loadMissing('assignment.driver.user');
        $assignment = $bus->assignment;
        $driver = $assignment?->driver;

        return [
            'id' => (int) $bus->id,
            'bus_number' => $bus->bus_number,
            'bus_name' => $bus->bus_name,
            'capacity' => (int) $bus->capacity,
            'bus_type' => $bus->bus_type,
            'status' => $bus->status,
            'created_at' => $bus->created_at?->toJSON(),
            'assigned_driver' => $driver ? self::driverSummary($driver) : null,
        ];
    }

    /**
     * Build the admin driver payload including linked user and assigned bus.
     *
     * @return array<string, mixed>
     */
    public static function driver(Driver $driver): array
    {
        $driver->loadMissing(['user', 'assignment.bus']);
        $assignment = $driver->assignment;
        $bus = $assignment?->bus;

        return [
            'id' => (int) $driver->id,
            'user_id' => (int) $driver->user_id,
            'driver_code' => $driver->driver_code,
            'license_number' => $driver->license_number,
            'license_expiry' => $driver->license_expiry?->format('Y-m-d'),
            'experience_years' => $driver->experience_years === null
                ? null
                : (int) $driver->experience_years,
            'availability_status' => $driver->availability_status,
            'created_at' => $driver->created_at?->toJSON(),
            'user' => self::driverUser($driver),
            'assigned_bus' => $bus ? self::busSummary($bus) : null,
        ];
    }

    /**
     * Compact driver details embedded inside a bus payload.
     *
     * @return array<string, mixed>
     */
    public static function driverSummary(Driver $driver): array
    {
        $driver->loadMissing('user');

        return [
            'id' => (int) $driver->id,
            'user_id' => (int) $driver->user_id,
            'driver_code' => $driver->driver_code,
            'license_number' => $driver->license_number,
            'license_expiry' => $driver->license_expiry?->format('Y-m-d'),
            'experience_years' => $driver->experience_years === null
                ? null
                : (int) $driver->experience_years,
            'availability_status' => $driver->availability_status,
            'user' => self::driverUser($driver),
        ];
    }

    /**
     * Compact bus details embedded inside a driver payload.
     *
     * @return array<string, mixed>
     */
    public static function busSummary(Bus $bus): array
    {
        return [
            'id' => (int) $bus->id,
            'bus_number' => $bus->bus_number,
            'bus_name' => $bus->bus_name,
            'capacity' => (int) $bus->capacity,
            'bus_type' => $bus->bus_type,
            'status' => $bus->status,
        ];
    }

    /**
     * Safe linked-user fields (never password or tokens).
     *
     * @return array<string, mixed>|null
     */
    private static function driverUser(Driver $driver): ?array
    {
        $user = $driver->user;

        if (! $user) {
            return null;
        }

        return [
            'id' => (int) $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'status' => $user->status,
        ];
    }
}
