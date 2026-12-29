<?php

namespace Tests\Feature\Api\V1;

use App\Models\Employee;
use App\Models\Role;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class EmployeeProfileTest extends TestCase
{
    use RefreshDatabase;

    private function employee(): Employee
    {
        $employee = Employee::factory()->create();
        $role = Role::create(['name' => 'Employee']);
        $employee->user->roles()->attach($role);
        Sanctum::actingAs($employee->user);

        return $employee;
    }

    public function test_profile_returns_employee_details(): void
    {
        $employee = $this->employee();

        $this->getJson('/api/v1/employee/profile')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.id', $employee->id)
            ->assertJsonPath('data.name', $employee->user->name)
            ->assertJsonPath('data.email', $employee->user->email)
            ->assertJsonPath('data.employee_code', $employee->employee_code)
            ->assertJsonPath('data.joining_date', $employee->joining_date->format('Y-m-d'));
    }

    public function test_phone_can_be_updated_and_cleared(): void
    {
        $employee = $this->employee();

        $this->putJson('/api/v1/employee/profile', ['phone' => '+91-9000000000'])
            ->assertOk()
            ->assertJsonPath('data.phone', '+91-9000000000');
        $this->assertDatabaseHas('users', ['id' => $employee->user_id, 'phone' => '+91-9000000000']);

        $this->putJson('/api/v1/employee/profile', ['phone' => null])
            ->assertOk()
            ->assertJsonPath('data.phone', null);
        $this->assertDatabaseHas('users', ['id' => $employee->user_id, 'phone' => null]);
    }

    public function test_phone_validation_reports_missing_and_invalid_values(): void
    {
        $this->employee();

        $this->putJson('/api/v1/employee/profile', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['phone'], 'errors');
        $this->putJson('/api/v1/employee/profile', ['phone' => 'not a number'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['phone'], 'errors');
    }
}
