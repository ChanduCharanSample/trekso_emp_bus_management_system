<?php

namespace Tests\Feature\Api\V1;

use App\Models\Bus;
use App\Models\BusDriverAssignment;
use App\Models\Driver;
use App\Models\Role;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class DriverManagementTest extends TestCase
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

    public function test_admin_can_list_and_show_drivers_with_user_and_bus_payload(): void
    {
        $assignedDriver = Driver::factory()->create([
            'driver_code' => 'DRV-LIST-01',
            'availability_status' => 'Assigned',
        ]);
        $plainDriver = Driver::factory()->create([
            'driver_code' => 'DRV-LIST-02',
            'availability_status' => 'Available',
        ]);
        $bus = Bus::factory()->create([
            'bus_number' => 'TS-DRV-01',
            'status' => 'Active',
        ]);
        BusDriverAssignment::create([
            'bus_id' => $bus->id,
            'driver_id' => $assignedDriver->id,
        ]);

        $response = $this->getJson('/api/v1/admin/drivers', $this->adminHeaders());

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Drivers retrieved successfully.',
            ])
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $assignedDriver->id)
            ->assertJsonPath('data.0.assigned_bus.id', $bus->id)
            ->assertJsonPath('data.0.assigned_bus.bus_number', 'TS-DRV-01')
            ->assertJsonPath('data.0.user.id', $assignedDriver->user_id)
            ->assertJsonPath('data.1.id', $plainDriver->id)
            ->assertJsonPath('data.1.assigned_bus', null)
            ->assertJsonMissingPath('data.0.user.password');

        $this->assertStringNotContainsString('$2y$', $response->getContent());

        $this->getJson("/api/v1/admin/drivers/{$assignedDriver->id}", $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('data.id', $assignedDriver->id)
            ->assertJsonPath('data.assigned_bus.id', $bus->id)
            ->assertJsonPath('data.user.id', $assignedDriver->user_id);

        $this->getJson('/api/v1/admin/drivers/999999', $this->adminHeaders())
            ->assertNotFound()
            ->assertExactJson([
                'success' => false,
                'message' => 'Driver not found.',
                'errors' => null,
                'data' => null,
            ]);
    }

    public function test_admin_can_create_driver_linked_to_existing_user_without_changing_user(): void
    {
        $user = User::factory()->create([
            'name' => 'Existing User',
            'email' => 'existing-driver@example.com',
            'password' => Hash::make(self::PASSWORD),
            'status' => 'Active',
        ]);
        $originalPassword = $user->password;
        $originalRoles = $user->roles()->pluck('roles.id')->all();

        $response = $this->postJson('/api/v1/admin/drivers', [
            'user_id' => $user->id,
            'driver_code' => '  DRV-NEW-01  ',
            'license_number' => '  DL-1234567890  ',
            'license_expiry' => '2030-12-31',
            'experience_years' => 7,
        ], $this->adminHeaders());

        $response->assertCreated()
            ->assertJson([
                'success' => true,
                'message' => 'Driver created successfully.',
                'data' => [
                    'user_id' => $user->id,
                    'driver_code' => 'DRV-NEW-01',
                    'license_number' => 'DL-1234567890',
                    'license_expiry' => '2030-12-31',
                    'experience_years' => 7,
                    'availability_status' => 'Available',
                    'assigned_bus' => null,
                    'user' => [
                        'id' => $user->id,
                        'name' => 'Existing User',
                        'email' => 'existing-driver@example.com',
                    ],
                ],
            ]);

        $user->refresh();
        $this->assertSame($originalPassword, $user->password);
        $this->assertSame($originalRoles, $user->roles()->pluck('roles.id')->all());
        $this->assertDatabaseHas('drivers', [
            'user_id' => $user->id,
            'driver_code' => 'DRV-NEW-01',
            'availability_status' => 'Available',
        ]);
    }

    public function test_admin_can_create_driver_with_new_user_account_and_driver_role(): void
    {
        $response = $this->postJson('/api/v1/admin/drivers', [
            'name' => '  New Driver  ',
            'email' => '  New.Driver@Example.com  ',
            'password' => self::PASSWORD,
            'phone' => '9876543210',
            'status' => 'Active',
            'driver_code' => 'DRV-NEW-USER-01',
            'license_number' => 'DL-NEW-USER-01',
            'license_expiry' => '2029-06-15',
            'experience_years' => 3,
            'availability_status' => 'Leave',
        ], $this->adminHeaders());

        $response->assertCreated()
            ->assertJson([
                'success' => true,
                'message' => 'Driver created successfully.',
                'data' => [
                    'driver_code' => 'DRV-NEW-USER-01',
                    'availability_status' => 'Leave',
                    'user' => [
                        'name' => 'New Driver',
                        'email' => 'new.driver@example.com',
                        'phone' => '9876543210',
                        'status' => 'Active',
                    ],
                ],
            ])
            ->assertJsonMissingPath('data.user.password');

        $user = User::where('email', 'new.driver@example.com')->firstOrFail();
        $this->assertTrue(Hash::check(self::PASSWORD, $user->password));
        $this->assertSame('New Driver', $user->name);
        $this->assertSame('Driver', $user->roles()->first()?->name);
        $this->assertDatabaseHas('drivers', [
            'user_id' => $user->id,
            'driver_code' => 'DRV-NEW-USER-01',
        ]);
    }

    public function test_create_driver_validates_duplicates_and_required_fields(): void
    {
        $existingUser = User::factory()->create(['email' => 'taken@example.com']);
        $existingDriver = Driver::factory()->create([
            'user_id' => $existingUser->id,
            'driver_code' => 'DRV-TAKEN-01',
        ]);

        $this->postJson('/api/v1/admin/drivers', [], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'driver_code',
                'license_number',
                'name',
                'email',
                'password',
            ]);

        $this->postJson('/api/v1/admin/drivers', [
            'user_id' => $existingUser->id,
            'driver_code' => $existingDriver->driver_code,
            'license_number' => 'DL-DUP-01',
            'license_expiry' => '15-06-2029',
            'experience_years' => -1,
            'availability_status' => 'Assigned',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'user_id',
                'driver_code',
                'license_expiry',
                'experience_years',
                'availability_status',
            ]);

        $this->postJson('/api/v1/admin/drivers', [
            'name' => 'Another User',
            'email' => 'taken@example.com',
            'password' => 'short',
            'driver_code' => 'DRV-TAKEN-02',
            'license_number' => 'DL-TAKEN-02',
            'status' => 'Suspended',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['email', 'password', 'status']);

        $this->postJson('/api/v1/admin/drivers', [
            'user_id' => 999999,
            'driver_code' => 'DRV-MISSING-USER',
            'license_number' => 'DL-MISSING-USER',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['user_id']);

        $this->assertDatabaseCount('drivers', 1);
    }

    public function test_admin_can_update_driver_profile_and_non_editable_fields_are_rejected(): void
    {
        $driver = Driver::factory()->create([
            'driver_code' => 'DRV-UPD-01',
            'license_number' => 'DL-UPD-01',
            'license_expiry' => '2028-01-01',
            'experience_years' => 4,
            'availability_status' => 'Available',
        ]);
        $other = Driver::factory()->create(['driver_code' => 'DRV-UPD-02']);

        $this->putJson("/api/v1/admin/drivers/{$driver->id}", [
            'driver_code' => '  DRV-UPD-01A  ',
            'license_number' => '  DL-UPD-01A  ',
            'license_expiry' => null,
            'experience_years' => 9,
            'availability_status' => 'On Trip',
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Driver updated successfully.',
                'data' => [
                    'id' => $driver->id,
                    'driver_code' => 'DRV-UPD-01A',
                    'license_number' => 'DL-UPD-01A',
                    'license_expiry' => null,
                    'experience_years' => 9,
                    'availability_status' => 'On Trip',
                ],
            ]);

        $this->putJson("/api/v1/admin/drivers/{$driver->id}", [
            'driver_code' => $other->driver_code,
            'license_expiry' => 'not-a-date',
            'experience_years' => 61,
            'availability_status' => 'Suspended',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors([
                'driver_code',
                'availability_status',
                'license_expiry',
                'experience_years',
            ]);

        foreach ([
            ['email' => 'hacked@example.com'],
            ['password' => 'NewPassword@123'],
            ['user_id' => $other->user_id],
            ['name' => 'Changed Name'],
            ['phone' => '1234567890'],
            ['status' => 'Inactive'],
        ] as $payload) {
            $this->putJson("/api/v1/admin/drivers/{$driver->id}", $payload, $this->adminHeaders())
                ->assertUnprocessable()
                ->assertJsonValidationErrors(array_key_first($payload));
        }

        $this->putJson('/api/v1/admin/drivers/999999', [
            'experience_years' => 2,
        ], $this->adminHeaders())
            ->assertNotFound()
            ->assertJsonPath('message', 'Driver not found.');
    }

    public function test_updating_driver_status_away_from_assigned_releases_bus_assignment(): void
    {
        $bus = Bus::factory()->create(['status' => 'Active']);
        $driver = Driver::factory()->create(['availability_status' => 'Assigned']);
        BusDriverAssignment::create([
            'bus_id' => $bus->id,
            'driver_id' => $driver->id,
        ]);

        $this->putJson("/api/v1/admin/drivers/{$driver->id}", [
            'availability_status' => 'Inactive',
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('data.availability_status', 'Inactive')
            ->assertJsonPath('data.assigned_bus', null);

        $this->assertDatabaseMissing('bus_driver_assignments', ['driver_id' => $driver->id]);
        $this->assertDatabaseHas('buses', ['id' => $bus->id, 'status' => 'Active']);
    }

    public function test_admin_can_delete_unreferenced_driver_but_conflicts_are_rejected(): void
    {
        $unreferenced = Driver::factory()->create(['availability_status' => 'Inactive']);
        $linkedUserId = $unreferenced->user_id;

        $this->deleteJson("/api/v1/admin/drivers/{$unreferenced->id}", [], $this->adminHeaders())
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Driver deleted successfully.',
                'data' => null,
            ]);

        $this->assertDatabaseMissing('drivers', ['id' => $unreferenced->id]);
        $this->assertDatabaseHas('users', ['id' => $linkedUserId]);

        $this->deleteJson('/api/v1/admin/drivers/999999', [], $this->adminHeaders())
            ->assertNotFound()
            ->assertJsonPath('message', 'Driver not found.');

        $bus = Bus::factory()->create();
        $driverWithTrip = Driver::factory()->create();
        Trip::factory()->create([
            'bus_id' => $bus->id,
            'driver_id' => $driverWithTrip->id,
        ]);

        $this->deleteJson("/api/v1/admin/drivers/{$driverWithTrip->id}", [], $this->adminHeaders())
            ->assertStatus(409)
            ->assertJson([
                'success' => false,
                'message' => 'Driver cannot be deleted because they have associated trips. Deactivate the driver instead.',
            ]);
        $this->assertDatabaseHas('drivers', ['id' => $driverWithTrip->id]);

        $assignedBus = Bus::factory()->create(['status' => 'Active']);
        $assignedDriver = Driver::factory()->create(['availability_status' => 'Assigned']);
        BusDriverAssignment::create([
            'bus_id' => $assignedBus->id,
            'driver_id' => $assignedDriver->id,
        ]);

        $this->deleteJson("/api/v1/admin/drivers/{$assignedDriver->id}", [], $this->adminHeaders())
            ->assertStatus(409)
            ->assertJson([
                'success' => false,
                'message' => 'Driver cannot be deleted while assigned to a bus. Remove the assignment first.',
            ]);
        $this->assertDatabaseHas('drivers', ['id' => $assignedDriver->id]);
    }

    public function test_driver_admin_routes_require_authentication_and_admin_role(): void
    {
        $driver = Driver::factory()->create();
        $requests = [
            ['GET', '/api/v1/admin/drivers'],
            ['GET', "/api/v1/admin/drivers/{$driver->id}"],
            ['POST', '/api/v1/admin/drivers'],
            ['PUT', "/api/v1/admin/drivers/{$driver->id}"],
            ['DELETE', "/api/v1/admin/drivers/{$driver->id}"],
        ];

        foreach ($requests as [$method, $uri]) {
            $this->json($method, $uri)
                ->assertUnauthorized()
                ->assertExactJson([
                    'success' => false,
                    'message' => 'Unauthenticated.',
                    'errors' => null,
                    'data' => null,
                ]);
        }

        foreach (['Employee', 'Driver', null] as $roleName) {
            $user = $this->userWithRole($roleName);
            $headers = $this->bearerHeaders($user);

            foreach ($requests as [$method, $uri]) {
                $this->json($method, $uri, [], $headers)
                    ->assertForbidden()
                    ->assertExactJson([
                        'success' => false,
                        'message' => 'Forbidden.',
                        'errors' => null,
                        'data' => null,
                    ]);
            }
        }
    }

    /**
     * @return array<string, string>
     */
    private function adminHeaders(): array
    {
        return $this->bearerHeaders($this->userWithRole('Admin'));
    }

    private function userWithRole(?string $roleName): User
    {
        $user = User::factory()->create([
            'name' => ($roleName ?? 'No Role').' User',
            'email' => strtolower($roleName ?? 'norole').uniqid().'@example.com',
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
}
