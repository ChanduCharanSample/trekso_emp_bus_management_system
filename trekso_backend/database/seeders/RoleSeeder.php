<?php

namespace Database\Seeders;

use App\Models\Role;
use Illuminate\Database\Seeder;

class RoleSeeder extends Seeder
{
    /**
     * Seed the fixed system roles.
     */
    public function run(): void
    {
        $roles = [
            ['name' => 'Admin', 'description' => 'System administrator with full access'],
            ['name' => 'Employee', 'description' => 'Employee who books and uses bus trips'],
            ['name' => 'Driver', 'description' => 'Driver assigned to buses and trips'],
        ];

        foreach ($roles as $role) {
            Role::firstOrCreate(
                ['name' => $role['name']],
                ['description' => $role['description']],
            );
        }
    }
}
