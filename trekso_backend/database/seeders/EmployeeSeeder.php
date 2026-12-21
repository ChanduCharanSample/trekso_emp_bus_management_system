<?php

namespace Database\Seeders;

use App\Models\Employee;
use App\Models\User;
use Illuminate\Database\Seeder;

class EmployeeSeeder extends Seeder
{
    /**
     * Seed synthetic employee profiles linked to seeded users.
     */
    public function run(): void
    {
        $employees = [
            [
                'email' => 'ravi.kumar@trekso.test',
                'employee_code' => 'EMP-0001',
                'department' => 'Engineering',
                'designation' => 'Senior Software Engineer',
                'office_location' => 'Hyderabad HQ',
                'joining_date' => '2022-04-11',
            ],
            [
                'email' => 'meena.sharma@trekso.test',
                'employee_code' => 'EMP-0002',
                'department' => 'Finance',
                'designation' => 'Accounts Executive',
                'office_location' => 'Hyderabad HQ',
                'joining_date' => '2021-08-02',
            ],
            [
                'email' => 'kiran.reddy@trekso.test',
                'employee_code' => 'EMP-0003',
                'department' => 'Operations',
                'designation' => 'Operations Executive',
                'office_location' => 'Vijayawada Office',
                'joining_date' => '2023-01-16',
            ],
            [
                'email' => 'suresh.babu@trekso.test',
                'employee_code' => 'EMP-0004',
                'department' => 'Customer Support',
                'designation' => 'Support Team Lead',
                'office_location' => 'Hyderabad HQ',
                'joining_date' => '2020-06-22',
            ],
            [
                'email' => 'anitha.rao@trekso.test',
                'employee_code' => 'EMP-0005',
                'department' => 'Human Resources',
                'designation' => 'HR Executive',
                'office_location' => 'Guntur Office',
                'joining_date' => '2024-03-04',
            ],
        ];

        foreach ($employees as $employeeData) {
            $user = User::where('email', $employeeData['email'])->firstOrFail();

            Employee::firstOrCreate(
                ['user_id' => $user->id],
                [
                    'employee_code' => $employeeData['employee_code'],
                    'department' => $employeeData['department'],
                    'designation' => $employeeData['designation'],
                    'office_location' => $employeeData['office_location'],
                    'joining_date' => $employeeData['joining_date'],
                ],
            );
        }
    }
}
