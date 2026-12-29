<?php

namespace Tests\Feature\Api\V1;

use App\Models\Employee;
use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class EmployeeProfileTest extends TestCase
{
    use RefreshDatabase;

    private const PASSWORD = 'Synthetic@12345';

    public function test_profile_returns_employee_details_and_uses_api_response_envelope(): void
    {
        $employee = $this->createEmployee();

        $response = $this->getJson('/api/v1/employee/profile', $this->headersFor($employee->user));

        $response->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Employee profile retrieved successfully.',
                'data' => [
                    'id' => $employee->id,
                    'employee_code' => $employee->employee_code,
                    'name' => $employee->user->name,
                    'email' => $employee->user->email,
                    'phone' => $employee->user->phone,
                    'department' => $employee->department,
                    'designation' => $employee->designation,
                    'office_location' => $employee->office_location,
                    'joining_date' => '2025-01-15',
                ],
            ]);

        $this->assertStringNotContainsString('password', $response->getContent());
        $this->assertStringNotContainsString('$2y$', $response->getContent());
        $this->assertStringNotContainsString(self::PASSWORD, $response->getContent());
    }

    public function test_phone_can_be_updated_and_cleared_without_changing_other_fields(): void
    {
        $employee = $this->createEmployee();
        $headers = $this->headersFor($employee->user);
        $originalPassword = $employee->user->password;
        $originalRoleIds = $employee->user->roles()->pluck('roles.id')->all();
        $originalEmployee = $employee->only([
            'id',
            'user_id',
            'employee_code',
            'department',
            'designation',
            'office_location',
        ]);

        $this->putJson('/api/v1/employee/profile', ['phone' => '+91-9000000000'], $headers)
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('message', 'Employee profile updated successfully.')
            ->assertJsonPath('data.id', $employee->id)
            ->assertJsonPath('data.employee_code', $employee->employee_code)
            ->assertJsonPath('data.name', $employee->user->name)
            ->assertJsonPath('data.email', $employee->user->email)
            ->assertJsonPath('data.phone', '+91-9000000000')
            ->assertJsonPath('data.department', $employee->department)
            ->assertJsonPath('data.designation', $employee->designation)
            ->assertJsonPath('data.office_location', $employee->office_location)
            ->assertJsonPath('data.joining_date', '2025-01-15');

        $this->assertDatabaseHas('users', [
            'id' => $employee->user_id,
            'phone' => '+91-9000000000',
        ]);
        $this->assertSame($originalPassword, $employee->user->fresh()->password);
        $this->assertSame($originalRoleIds, $employee->user->fresh()->roles()->pluck('roles.id')->all());
        $this->assertSame($originalEmployee, $employee->fresh()->only(array_keys($originalEmployee)));

        $this->putJson('/api/v1/employee/profile', ['phone' => null], $headers)
            ->assertOk()
            ->assertJsonPath('data.phone', null)
            ->assertJsonPath('data.id', $employee->id);

        $this->assertDatabaseHas('users', [
            'id' => $employee->user_id,
            'phone' => null,
        ]);
    }

    public function test_phone_can_be_updated_with_supported_formats(): void
    {
        $employee = $this->createEmployee();
        $headers = $this->headersFor($employee->user);

        foreach (['9000000000', '+91 (900) 000-0000', '040-2345-6789'] as $phone) {
            $this->putJson('/api/v1/employee/profile', ['phone' => $phone], $headers)
                ->assertOk()
                ->assertJsonPath('data.phone', $phone);
        }
    }

    public function test_validation_rejects_missing_invalid_and_malformed_phone_values(): void
    {
        $employee = $this->createEmployee();
        $headers = $this->headersFor($employee->user);
        $originalPhone = $employee->user->phone;

        $this->putJson('/api/v1/employee/profile', [], $headers)
            ->assertUnprocessable()
            ->assertExactJson([
                'success' => false,
                'message' => 'Validation failed.',
                'errors' => [
                    'phone' => ['The phone field must be present.'],
                ],
                'data' => null,
            ]);

        $invalidPhones = [
            'not a number',
            '+',
            '123456789012345678901',
            'abc123',
            '++91-9000000000',
            12345,
            ['+91-9000000000'],
        ];

        foreach ($invalidPhones as $invalidPhone) {
            $this->putJson('/api/v1/employee/profile', ['phone' => $invalidPhone], $headers)
                ->assertUnprocessable()
                ->assertJson([
                    'success' => false,
                    'message' => 'Validation failed.',
                    'data' => null,
                ])
                ->assertJsonValidationErrors(['phone'], 'errors');
        }

        $this->assertDatabaseHas('users', [
            'id' => $employee->user_id,
            'phone' => $originalPhone,
        ]);
    }

    public function test_malformed_json_returns_validation_error(): void
    {
        $employee = $this->createEmployee();
        $token = $this->tokenFor($employee->user);

        $response = $this->call(
            'PUT',
            '/api/v1/employee/profile',
            [],
            [],
            [],
            [
                'HTTP_ACCEPT' => 'application/json',
                'CONTENT_TYPE' => 'application/json',
                'HTTP_AUTHORIZATION' => 'Bearer '.$token,
            ],
            '{"phone":'
        );

        $response->assertUnprocessable()
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonValidationErrors(['phone'], 'errors');

        $this->assertDatabaseHas('users', [
            'id' => $employee->user_id,
            'phone' => $employee->user->phone,
        ]);
    }

    public function test_profile_endpoints_require_valid_authentication(): void
    {
        $employee = $this->createEmployee();
        $originalPhone = $employee->user->phone;
        $unauthenticated = $this->unauthenticatedPayload();

        $this->getJson('/api/v1/employee/profile')
            ->assertUnauthorized()
            ->assertExactJson($unauthenticated);

        $this->putJson('/api/v1/employee/profile', ['phone' => '+91-9111111111'])
            ->assertUnauthorized()
            ->assertExactJson($unauthenticated);

        $invalidHeaders = ['Authorization' => 'Bearer invalid-token'];

        $this->getJson('/api/v1/employee/profile', $invalidHeaders)
            ->assertUnauthorized()
            ->assertExactJson($unauthenticated);

        $this->putJson('/api/v1/employee/profile', ['phone' => '+91-9111111111'], $invalidHeaders)
            ->assertUnauthorized()
            ->assertExactJson($unauthenticated);

        $this->assertDatabaseHas('users', [
            'id' => $employee->user_id,
            'phone' => $originalPhone,
        ]);
    }

    public function test_expired_and_revoked_tokens_are_rejected(): void
    {
        $employee = $this->createEmployee();
        $unauthenticated = $this->unauthenticatedPayload();

        $expiredToken = $employee->user->createToken('expired-token');
        $expiredToken->accessToken->forceFill(['expires_at' => now()->subMinute()])->save();

        $this->getJson('/api/v1/employee/profile', [
            'Authorization' => 'Bearer '.$expiredToken->plainTextToken,
        ])->assertUnauthorized()->assertExactJson($unauthenticated);

        $this->putJson('/api/v1/employee/profile', ['phone' => '+91-9222222222'], [
            'Authorization' => 'Bearer '.$expiredToken->plainTextToken,
        ])->assertUnauthorized()->assertExactJson($unauthenticated);

        $revokedToken = $employee->user->createToken('revoked-token');

        $this->getJson('/api/v1/employee/profile', [
            'Authorization' => 'Bearer '.$revokedToken->plainTextToken,
        ])->assertOk();

        $revokedToken->accessToken->delete();
        $this->app['auth']->forgetGuards();

        $this->getJson('/api/v1/employee/profile', [
            'Authorization' => 'Bearer '.$revokedToken->plainTextToken,
        ])->assertUnauthorized()->assertExactJson($unauthenticated);
    }

    public function test_non_employee_roles_are_forbidden_even_with_spoofed_role_data(): void
    {
        $forbidden = $this->forbiddenPayload();

        foreach (['Admin', 'Driver'] as $roleName) {
            $employee = $this->createEmployee([], [], [$roleName]);
            $headers = $this->headersFor($employee->user);

            $this->getJson('/api/v1/employee/profile', $headers)
                ->assertForbidden()
                ->assertExactJson($forbidden);

            $this->putJson('/api/v1/employee/profile', ['phone' => '+91-9333333333'], $headers)
                ->assertForbidden()
                ->assertExactJson($forbidden);

            $this->getJson(
                '/api/v1/employee/profile?role=Employee',
                array_merge($headers, [
                    'X-Role' => 'Employee',
                    'X-Employee-Id' => (string) $employee->id,
                ])
            )->assertForbidden()->assertExactJson($forbidden);

            $this->assertDatabaseHas('users', [
                'id' => $employee->user_id,
                'phone' => $employee->user->phone,
            ]);
        }

        $userWithoutRole = User::factory()->create([
            'password' => Hash::make(self::PASSWORD),
            'phone' => '+91-9000000005',
        ]);
        $employeeWithoutRole = Employee::factory()->create([
            'user_id' => $userWithoutRole->id,
        ]);
        $headers = $this->headersFor($userWithoutRole);

        $this->getJson('/api/v1/employee/profile', $headers)
            ->assertForbidden()
            ->assertExactJson($forbidden);

        $this->putJson('/api/v1/employee/profile', ['phone' => '+91-9333333334'], $headers)
            ->assertForbidden()
            ->assertExactJson($forbidden);

        $this->assertDatabaseHas('users', [
            'id' => $userWithoutRole->id,
            'phone' => '+91-9000000005',
        ]);
        $this->assertDatabaseHas('employees', [
            'id' => $employeeWithoutRole->id,
            'user_id' => $userWithoutRole->id,
        ]);
    }

    public function test_missing_employee_relationship_returns_not_found_and_does_not_update_phone(): void
    {
        $user = User::factory()->create([
            'password' => Hash::make(self::PASSWORD),
            'phone' => '+91-9000000006',
        ]);
        $user->roles()->attach($this->createRole('Employee'));
        $headers = $this->headersFor($user);

        $this->getJson('/api/v1/employee/profile', $headers)
            ->assertNotFound()
            ->assertExactJson([
                'success' => false,
                'message' => 'Employee profile not found.',
                'errors' => null,
                'data' => null,
            ]);

        $this->putJson('/api/v1/employee/profile', ['phone' => '+91-9444444444'], $headers)
            ->assertNotFound()
            ->assertExactJson([
                'success' => false,
                'message' => 'Employee profile not found.',
                'errors' => null,
                'data' => null,
            ]);

        $this->assertDatabaseHas('users', [
            'id' => $user->id,
            'phone' => '+91-9000000006',
        ]);
    }

    public function test_employee_a_cannot_read_employee_b_profile_through_request_parameters(): void
    {
        $employeeA = $this->createEmployee([
            'name' => 'Employee Alpha',
            'email' => 'alpha.employee@example.test',
            'phone' => '+91-9000000011',
        ], [
            'employee_code' => 'EMP-ISO-A',
            'office_location' => 'Hyderabad HQ',
        ]);
        $employeeB = $this->createEmployee([
            'name' => 'Employee Beta',
            'email' => 'beta.employee@example.test',
            'phone' => '+91-9000000022',
        ], [
            'employee_code' => 'EMP-ISO-B',
            'office_location' => 'Vijayawada Office',
        ]);

        $response = $this->getJson(
            '/api/v1/employee/profile?'
            .http_build_query([
                'employee_id' => $employeeB->id,
                'id' => $employeeB->id,
                'user_id' => $employeeB->user_id,
                'employee_code' => $employeeB->employee_code,
                'email' => $employeeB->user->email,
            ]),
            array_merge($this->headersFor($employeeA->user), [
                'X-Employee-Id' => (string) $employeeB->id,
                'X-User-Id' => (string) $employeeB->user_id,
            ])
        );

        $response->assertOk()
            ->assertJsonPath('data.id', $employeeA->id)
            ->assertJsonPath('data.employee_code', 'EMP-ISO-A')
            ->assertJsonPath('data.name', 'Employee Alpha')
            ->assertJsonPath('data.email', 'alpha.employee@example.test')
            ->assertJsonPath('data.phone', '+91-9000000011')
            ->assertJsonPath('data.office_location', 'Hyderabad HQ');

        $this->assertStringNotContainsString('EMP-ISO-B', $response->getContent());
        $this->assertStringNotContainsString('beta.employee@example.test', $response->getContent());
        $this->assertStringNotContainsString('+91-9000000022', $response->getContent());
    }

    public function test_employee_a_cannot_update_employee_b_by_supplying_another_employee_identity(): void
    {
        $employeeA = $this->createEmployee([
            'phone' => '+91-9000000031',
        ], [
            'employee_code' => 'EMP-ISO-PUT-A',
        ]);
        $employeeB = $this->createEmployee([
            'phone' => '+91-9000000032',
        ], [
            'employee_code' => 'EMP-ISO-PUT-B',
        ]);

        $this->putJson(
            '/api/v1/employee/profile?employee_id='.$employeeB->id.'&user_id='.$employeeB->user_id,
            ['phone' => '+91-9555555555'],
            $this->headersFor($employeeA->user)
        )->assertUnprocessable()
            ->assertJsonValidationErrors(['employee_id', 'user_id'], 'errors');

        $this->putJson(
            '/api/v1/employee/profile',
            [
                'phone' => '+91-9666666666',
                'employee_id' => $employeeB->id,
            ],
            $this->headersFor($employeeA->user)
        )->assertUnprocessable()
            ->assertJsonValidationErrors(['employee_id'], 'errors');

        $this->assertDatabaseHas('users', [
            'id' => $employeeA->user_id,
            'phone' => '+91-9000000031',
        ]);
        $this->assertDatabaseHas('users', [
            'id' => $employeeB->user_id,
            'phone' => '+91-9000000032',
        ]);

        $this->putJson(
            '/api/v1/employee/profile',
            ['phone' => '+91-9555555555'],
            $this->headersFor($employeeA->user)
        )->assertOk()
            ->assertJsonPath('data.id', $employeeA->id)
            ->assertJsonPath('data.employee_code', 'EMP-ISO-PUT-A')
            ->assertJsonPath('data.phone', '+91-9555555555');

        $this->assertDatabaseHas('users', [
            'id' => $employeeA->user_id,
            'phone' => '+91-9555555555',
        ]);
        $this->assertDatabaseHas('users', [
            'id' => $employeeB->user_id,
            'phone' => '+91-9000000032',
        ]);

        $this->getJson('/api/v1/employee/profile', $this->headersFor($employeeB->user))
            ->assertOk()
            ->assertJsonPath('data.id', $employeeB->id)
            ->assertJsonPath('data.employee_code', 'EMP-ISO-PUT-B')
            ->assertJsonPath('data.phone', '+91-9000000032');
    }

    public function test_restricted_fields_cannot_be_modified_through_mass_assignment(): void
    {
        $employee = $this->createEmployee();
        $otherEmployee = $this->createEmployee();
        $headers = $this->headersFor($employee->user);
        $user = $employee->user->fresh();
        $roleIds = $user->roles()->pluck('roles.id')->all();
        $originalPassword = $user->password;
        $originalUser = [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'status' => $user->status,
        ];
        $originalEmployee = $employee->only([
            'id',
            'user_id',
            'employee_code',
            'department',
            'designation',
            'office_location',
        ]);
        $originalJoiningDate = $employee->joining_date->format('Y-m-d');

        $restrictedPayloads = [
            'user_id' => $otherEmployee->user_id,
            'employee_id' => $otherEmployee->id,
            'id' => $otherEmployee->id,
            'employee_code' => 'EMP-HIJACKED',
            'name' => 'Hijacked Name',
            'email' => 'hijacked@example.test',
            'password' => 'Hijacked@12345',
            'status' => 'Inactive',
            'role' => 'Admin',
            'roles' => ['Admin'],
            'is_admin' => true,
            'permissions' => ['admin'],
            'department' => 'Hijacked Department',
            'designation' => 'Hijacked Designation',
            'office_location' => 'Hijacked Office',
            'joining_date' => '1999-01-01',
        ];

        foreach ($restrictedPayloads as $field => $value) {
            $this->putJson(
                '/api/v1/employee/profile',
                [
                    'phone' => '+91-9777777777',
                    $field => $value,
                ],
                $headers
            )->assertUnprocessable()
                ->assertJson([
                    'success' => false,
                    'message' => 'Validation failed.',
                    'data' => null,
                ])
                ->assertJsonValidationErrors([$field], 'errors');
        }

        $this->assertSame($originalUser, $employee->user->fresh()->only(array_keys($originalUser)));
        $this->assertSame($originalPassword, $employee->user->fresh()->password);
        $this->assertSame($roleIds, $employee->user->fresh()->roles()->pluck('roles.id')->all());
        $this->assertSame($originalEmployee, $employee->fresh()->only(array_keys($originalEmployee)));
        $this->assertSame($originalJoiningDate, $employee->fresh()->joining_date->format('Y-m-d'));
        $this->assertDatabaseHas('users', [
            'id' => $otherEmployee->user_id,
            'phone' => $otherEmployee->user->phone,
        ]);
    }

    /**
     * @param  array<string, mixed>  $userOverrides
     * @param  array<string, mixed>  $employeeOverrides
     * @param  list<string>  $roleNames
     */
    private function createEmployee(
        array $userOverrides = [],
        array $employeeOverrides = [],
        array $roleNames = ['Employee']
    ): Employee {
        $user = User::factory()->create(array_merge([
            'name' => 'Synthetic Employee',
            'email' => fake()->unique()->safeEmail(),
            'password' => Hash::make(self::PASSWORD),
            'phone' => '+91-9000000000',
            'status' => 'Active',
        ], $userOverrides));

        $employee = Employee::factory()->create(array_merge([
            'user_id' => $user->id,
            'employee_code' => 'EMP-'.fake()->unique()->numerify('######'),
            'department' => 'Engineering',
            'designation' => 'Software Engineer',
            'office_location' => 'Hyderabad HQ',
            'joining_date' => '2025-01-15',
        ], $employeeOverrides));

        foreach ($roleNames as $roleName) {
            $user->roles()->attach($this->createRole($roleName));
        }

        return $employee->load('user.roles');
    }

    private function createRole(string $name): Role
    {
        return Role::firstOrCreate(
            ['name' => $name],
            ['description' => $name.' role'],
        );
    }

    private function tokenFor(User $user): string
    {
        return $user->createToken('day11-test-token')->plainTextToken;
    }

    /**
     * @return array<string, string>
     */
    private function headersFor(User $user): array
    {
        // Feature tests reuse the application instance; reset cached guards so
        // each bearer token is authenticated as a fresh HTTP request.
        $this->app['auth']->forgetGuards();

        return ['Authorization' => 'Bearer '.$this->tokenFor($user)];
    }

    /**
     * @return array<string, mixed>
     */
    private function forbiddenPayload(): array
    {
        return [
            'success' => false,
            'message' => 'Forbidden.',
            'errors' => null,
            'data' => null,
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function unauthenticatedPayload(): array
    {
        return [
            'success' => false,
            'message' => 'Unauthenticated.',
            'errors' => null,
            'data' => null,
        ];
    }
}
