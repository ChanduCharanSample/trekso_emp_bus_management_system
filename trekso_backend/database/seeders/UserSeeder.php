<?php

namespace Database\Seeders;

use App\Models\Role;
use App\Models\User;
use App\Models\UserRole;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class UserSeeder extends Seeder
{
    /**
     * Shared password for synthetic local development accounts.
     * All sample users use hashed passwords; no real credentials are stored.
     */
    private const DEFAULT_PASSWORD = 'Trekso@123';

    /**
     * Seed sample user accounts and assign their roles.
     */
    public function run(): void
    {
        $users = [
            ['name' => 'Admin User', 'email' => 'admin@trekso.test', 'phone' => '+91-9000000001', 'role' => 'Admin'],
            ['name' => 'Ravi Kumar', 'email' => 'ravi.kumar@trekso.test', 'phone' => '+91-9000000002', 'role' => 'Employee'],
            ['name' => 'Meena Sharma', 'email' => 'meena.sharma@trekso.test', 'phone' => '+91-9000000003', 'role' => 'Employee'],
            ['name' => 'Kiran Reddy', 'email' => 'kiran.reddy@trekso.test', 'phone' => '+91-9000000004', 'role' => 'Employee'],
            ['name' => 'Suresh Babu', 'email' => 'suresh.babu@trekso.test', 'phone' => '+91-9000000005', 'role' => 'Employee'],
            ['name' => 'Anitha Rao', 'email' => 'anitha.rao@trekso.test', 'phone' => '+91-9000000006', 'role' => 'Employee'],
            ['name' => 'Venkat Rao', 'email' => 'venkat.rao@trekso.test', 'phone' => '+91-9000000007', 'role' => 'Driver'],
            ['name' => 'Srinivas Rao', 'email' => 'srinivas.rao@trekso.test', 'phone' => '+91-9000000008', 'role' => 'Driver'],
        ];

        foreach ($users as $userData) {
            $user = User::firstOrCreate(
                ['email' => $userData['email']],
                [
                    'name' => $userData['name'],
                    'password' => Hash::make(self::DEFAULT_PASSWORD),
                    'phone' => $userData['phone'],
                    'status' => 'Active',
                ],
            );

            $role = Role::where('name', $userData['role'])->firstOrFail();

            UserRole::firstOrCreate([
                'user_id' => $user->id,
                'role_id' => $role->id,
            ]);
        }
    }
}
