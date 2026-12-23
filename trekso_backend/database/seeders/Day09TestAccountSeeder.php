<?php

namespace Database\Seeders;

use App\Models\Role;
use App\Models\User;
use App\Models\UserRole;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class Day09TestAccountSeeder extends Seeder
{
    /**
     * Synthetic local development password for Day 09 test accounts.
     * These accounts and password must never be used in production.
     */
    private const DEVELOPMENT_PASSWORD = 'Trekso@Day09';

    /**
     * Seed the synthetic Day 09 authentication and RBAC accounts.
     */
    public function run(): void
    {
        if (app()->environment('production')) {
            return;
        }

        $accounts = [
            ['name' => 'Rahul Kumar', 'email' => 'rahul@example.com', 'phone' => '+91-9000000901', 'role' => 'Employee'],
            ['name' => 'Arjun Kumar', 'email' => 'arjun@example.com', 'phone' => '+91-9000000902', 'role' => 'Driver'],
            ['name' => 'Admin User', 'email' => 'admin@example.com', 'phone' => '+91-9000000903', 'role' => 'Admin'],
        ];

        foreach ($accounts as $account) {
            $user = User::firstOrCreate(
                ['email' => $account['email']],
                [
                    'name' => $account['name'],
                    'password' => Hash::make(self::DEVELOPMENT_PASSWORD),
                    'phone' => $account['phone'],
                    'status' => 'Active',
                ],
            );

            $role = Role::whereRaw('LOWER(name) = ?', [strtolower($account['role'])])->firstOrFail();

            UserRole::firstOrCreate([
                'user_id' => $user->id,
                'role_id' => $role->id,
            ]);
        }
    }
}
