<?php

namespace Tests\Feature\Api\V1;

use App\Models\Employee;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class EmployeeApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_get_all_employees_returns_successful_response(): void
    {
        $employees = Employee::factory()->count(2)->create();

        $response = $this->getJson('/api/v1/employees');

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Employees retrieved successfully.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    '*' => [
                        'id',
                        'user_id',
                        'employee_code',
                        'department',
                        'designation',
                        'office_location',
                        'joining_date',
                        'created_at',
                        'user' => ['id', 'name', 'email', 'phone', 'status'],
                    ],
                ],
            ])
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $employees->first()->id)
            ->assertJsonMissingPath('data.0.user.password');

        $this->assertStringNotContainsString('password', $response->getContent());
        $this->assertStringNotContainsString('$2y$', $response->getContent());
    }

    public function test_get_employee_by_existing_id_returns_employee_details(): void
    {
        $employee = Employee::factory()->create([
            'employee_code' => 'EMP-API-SHOW',
            'department' => 'Engineering',
        ]);

        $response = $this->getJson("/api/v1/employees/{$employee->id}");

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Employee retrieved successfully.',
            ])
            ->assertJsonPath('data.id', $employee->id)
            ->assertJsonPath('data.employee_code', 'EMP-API-SHOW')
            ->assertJsonPath('data.user.email', $employee->user->email)
            ->assertJsonMissingPath('data.user.password');

        $this->assertStringNotContainsString('password', $response->getContent());
    }

    public function test_get_non_existing_employee_returns_not_found_error(): void
    {
        $response = $this->getJson('/api/v1/employees/999999');

        $response->assertNotFound()
            ->assertExactJson([
                'success' => false,
                'message' => 'Employee not found.',
                'errors' => null,
                'data' => null,
            ]);
    }

    public function test_create_employee_with_valid_data_returns_created_response(): void
    {
        $payload = [
            'name' => 'Synthetic API Employee',
            'email' => 'synthetic.api.employee@trekso.test',
            'password' => 'Synthetic@123',
            'phone' => '+91-9000000123',
            'employee_code' => 'EMP-API-0001',
            'department' => 'Engineering',
            'designation' => 'QA Engineer',
            'office_location' => 'Hyderabad HQ',
            'joining_date' => '2026-12-22',
        ];

        $response = $this->postJson('/api/v1/employees', $payload);

        $response->assertCreated()
            ->assertJson([
                'success' => true,
                'message' => 'Employee created successfully.',
            ])
            ->assertJsonPath('data.employee_code', 'EMP-API-0001')
            ->assertJsonPath('data.user.email', 'synthetic.api.employee@trekso.test')
            ->assertJsonPath('data.user.status', 'Active')
            ->assertJsonMissingPath('data.user.password');

        $this->assertStringNotContainsString('Synthetic@123', $response->getContent());
        $this->assertStringNotContainsString('$2y$', $response->getContent());

        $this->assertDatabaseHas('users', [
            'name' => 'Synthetic API Employee',
            'email' => 'synthetic.api.employee@trekso.test',
            'phone' => '+91-9000000123',
            'status' => 'Active',
        ]);

        $this->assertDatabaseHas('employees', [
            'employee_code' => 'EMP-API-0001',
            'department' => 'Engineering',
            'designation' => 'QA Engineer',
            'office_location' => 'Hyderabad HQ',
        ]);

        $employee = Employee::with('user')->where('employee_code', 'EMP-API-0001')->firstOrFail();

        $this->assertSame('Synthetic API Employee', $employee->user->name);
        $this->assertSame('2026-12-22', $employee->joining_date->format('Y-m-d'));
        $this->assertNotSame('Synthetic@123', $employee->user->password);
        $this->assertTrue(Hash::check('Synthetic@123', $employee->user->password));
        $this->assertDatabaseCount('users', 1);
        $this->assertDatabaseCount('employees', 1);
    }

    public function test_create_employee_with_empty_body_returns_validation_error(): void
    {
        $response = $this->postJson('/api/v1/employees', []);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'errors' => ['name', 'email', 'password', 'employee_code'],
                'data',
            ])
            ->assertJsonValidationErrors(['name', 'email', 'password', 'employee_code'], 'errors');

        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('employees', 0);
    }

    public function test_create_employee_with_invalid_email_returns_validation_error(): void
    {
        $response = $this->postJson('/api/v1/employees', [
            'name' => 'Synthetic API Employee',
            'email' => 'not-an-email',
            'password' => 'Synthetic@123',
            'employee_code' => 'EMP-API-0002',
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonValidationErrors(['email'], 'errors');

        $this->assertDatabaseCount('users', 0);
        $this->assertDatabaseCount('employees', 0);
    }

    public function test_create_employee_rejects_duplicate_email_and_employee_code(): void
    {
        $existing = Employee::factory()->create();

        $response = $this->postJson('/api/v1/employees', [
            'name' => 'Duplicate Synthetic Employee',
            'email' => $existing->user->email,
            'password' => 'Synthetic@123',
            'employee_code' => $existing->employee_code,
            'department' => 'Finance',
        ]);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonValidationErrors(['email', 'employee_code'], 'errors');

        $this->assertDatabaseCount('users', 1);
        $this->assertDatabaseCount('employees', 1);
    }

    public function test_unknown_api_v1_route_returns_consistent_not_found_response(): void
    {
        $this->getJson('/api/v1/unknown')
            ->assertNotFound()
            ->assertExactJson([
                'success' => false,
                'message' => 'Resource not found.',
                'errors' => null,
                'data' => null,
            ]);
    }
}
