<?php

namespace Tests\Feature\Api\V1;

use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class RbacApiTest extends TestCase
{
    use RefreshDatabase;

    private const PASSWORD = 'Synthetic@12345';

    protected function setUp(): void
    {
        parent::setUp();

        foreach (['Admin', 'Employee', 'Driver'] as $roleName) {
            Role::firstOrCreate(
                ['name' => $roleName],
                ['description' => $roleName.' role'],
            );
        }
    }

    public function test_employee_can_access_employee_dashboard_only(): void
    {
        $employee = $this->createUserWithRole('rahul@example.com', 'Employee');
        $headers = $this->bearerHeaders($employee);

        $response = $this->getJson('/api/v1/employee/dashboard', $headers);

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Employee dashboard retrieved successfully.',
                'data' => [
                    'user' => [
                        'id' => $employee->id,
                        'email' => 'rahul@example.com',
                    ],
                ],
            ])
            ->assertJsonPath('data.user.roles.0.name', 'Employee')
            ->assertJsonMissingPath('data.user.password');

        $this->assertStringNotContainsString('password', $response->getContent());
        $this->assertStringNotContainsString('$2y$', $response->getContent());

        $this->getJson('/api/v1/driver/dashboard', $headers)
            ->assertForbidden()
            ->assertExactJson($this->forbiddenPayload());

        $this->getJson('/api/v1/admin/dashboard', $headers)
            ->assertForbidden()
            ->assertExactJson($this->forbiddenPayload());

        $this->getJson('/api/v1/admin/employees', $headers)
            ->assertForbidden()
            ->assertExactJson($this->forbiddenPayload());
    }

    public function test_driver_can_access_driver_dashboard_only(): void
    {
        $driver = $this->createUserWithRole('arjun@example.com', 'Driver');
        $headers = $this->bearerHeaders($driver);

        $this->getJson('/api/v1/driver/dashboard', $headers)
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Driver dashboard retrieved successfully.',
                'data' => [
                    'user' => [
                        'id' => $driver->id,
                        'email' => 'arjun@example.com',
                    ],
                    'driver' => null,
                    'assigned_trips_count' => 0,
                ],
            ])
            ->assertJsonPath('data.user.roles.0.name', 'Driver');

        $this->getJson('/api/v1/employee/dashboard', $headers)
            ->assertForbidden()
            ->assertExactJson($this->forbiddenPayload());

        $this->getJson('/api/v1/admin/dashboard', $headers)
            ->assertForbidden()
            ->assertExactJson($this->forbiddenPayload());

        $this->getJson('/api/v1/admin/buses', $headers)
            ->assertForbidden()
            ->assertExactJson($this->forbiddenPayload());
    }

    public function test_admin_can_access_admin_dashboard_and_listing_endpoints(): void
    {
        $admin = $this->createUserWithRole('admin@example.com', 'Admin');
        $headers = $this->bearerHeaders($admin);

        $this->getJson('/api/v1/admin/dashboard', $headers)
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Admin dashboard retrieved successfully.',
                'data' => [
                    'user' => [
                        'id' => $admin->id,
                        'email' => 'admin@example.com',
                    ],
                ],
            ])
            ->assertJsonPath('data.user.roles.0.name', 'Admin')
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'user' => ['id', 'name', 'email', 'phone', 'status', 'roles'],
                    'counts' => ['employees', 'drivers', 'buses', 'trips'],
                ],
            ]);

        $this->getJson('/api/v1/admin/employees', $headers)
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Employees retrieved successfully.',
            ])
            ->assertJsonPath('data', []);

        $this->getJson('/api/v1/admin/buses', $headers)
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Buses retrieved successfully.',
            ])
            ->assertJsonPath('data', []);

        $this->getJson('/api/v1/admin/trips', $headers)
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Trips retrieved successfully.',
            ])
            ->assertJsonPath('data', []);
    }

    public function test_user_without_role_is_forbidden_from_role_protected_endpoints(): void
    {
        $user = $this->createUserWithRole('norole@example.com', null);
        $headers = $this->bearerHeaders($user);

        foreach ([
            '/api/v1/employee/dashboard',
            '/api/v1/driver/dashboard',
            '/api/v1/admin/dashboard',
            '/api/v1/admin/employees',
        ] as $uri) {
            $this->getJson($uri, $headers)
                ->assertForbidden()
                ->assertExactJson($this->forbiddenPayload());
        }

        $this->getJson('/api/v1/profile', $headers)
            ->assertOk()
            ->assertJsonPath('data.email', 'norole@example.com')
            ->assertJsonPath('data.roles', []);
    }

    public function test_unauthenticated_and_invalid_token_requests_are_rejected_on_protected_routes(): void
    {
        $this->getJson('/api/v1/employee/dashboard')
            ->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);

        $this->getJson('/api/v1/admin/dashboard', [
            'Authorization' => 'Bearer invalid-token',
        ])->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);

        $this->postJson('/api/v1/logout')
            ->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);
    }

    public function test_employee_cannot_spoof_admin_role_with_request_data(): void
    {
        $employee = $this->createUserWithRole('rahul@example.com', 'Employee');

        $this->getJson('/api/v1/admin/dashboard?role=admin', [
            'Authorization' => 'Bearer '.$employee->createToken('test-token')->plainTextToken,
            'X-Role' => 'Admin',
        ])->assertForbidden()
            ->assertExactJson($this->forbiddenPayload());
    }

    private function createUserWithRole(string $email, ?string $roleName): User
    {
        $user = User::factory()->create([
            'name' => $roleName ? $roleName.' User' : 'No Role User',
            'email' => $email,
            'password' => Hash::make(self::PASSWORD),
            'status' => 'Active',
        ]);

        if ($roleName !== null) {
            $role = Role::where('name', $roleName)->firstOrFail();
            $user->roles()->attach($role->id);
        }

        return $user;
    }

    /**
     * @return array<string, string>
     */
    private function bearerHeaders(User $user): array
    {
        return [
            'Authorization' => 'Bearer '.$user->createToken('test-token')->plainTextToken,
        ];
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
}
