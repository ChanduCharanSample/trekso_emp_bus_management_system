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

class FleetAssignmentTest extends TestCase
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

    public function test_admin_can_assign_available_driver_to_active_bus(): void
    {
        $bus = Bus::factory()->create(['status' => 'Active']);
        $driver = Driver::factory()->create([
            'driver_code' => 'DRV-ASSIGN-01',
            'availability_status' => 'Available',
        ]);

        $response = $this->postJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [
            'driver_id' => $driver->id,
        ], $this->adminHeaders());

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Driver assigned successfully.',
                'data' => [
                    'id' => $bus->id,
                    'assigned_driver' => [
                        'id' => $driver->id,
                        'driver_code' => 'DRV-ASSIGN-01',
                        'availability_status' => 'Assigned',
                    ],
                ],
            ]);

        $this->assertDatabaseHas('bus_driver_assignments', [
            'bus_id' => $bus->id,
            'driver_id' => $driver->id,
        ]);
        $this->assertDatabaseHas('drivers', [
            'id' => $driver->id,
            'availability_status' => 'Assigned',
        ]);

        $this->getJson("/api/v1/admin/drivers/{$driver->id}", $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('data.availability_status', 'Assigned')
            ->assertJsonPath('data.assigned_bus.id', $bus->id)
            ->assertJsonPath('data.assigned_bus.bus_number', $bus->bus_number);
    }

    public function test_assigning_new_driver_releases_previous_driver(): void
    {
        $bus = Bus::factory()->create(['status' => 'Active']);
        $firstDriver = Driver::factory()->create(['availability_status' => 'Assigned']);
        $secondDriver = Driver::factory()->create(['availability_status' => 'Available']);
        BusDriverAssignment::create([
            'bus_id' => $bus->id,
            'driver_id' => $firstDriver->id,
        ]);

        $this->postJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [
            'driver_id' => $secondDriver->id,
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('data.assigned_driver.id', $secondDriver->id)
            ->assertJsonPath('data.assigned_driver.availability_status', 'Assigned');

        $this->assertDatabaseMissing('bus_driver_assignments', ['driver_id' => $firstDriver->id]);
        $this->assertDatabaseHas('bus_driver_assignments', ['driver_id' => $secondDriver->id]);
        $this->assertDatabaseHas('drivers', ['id' => $firstDriver->id, 'availability_status' => 'Available']);
        $this->assertDatabaseHas('drivers', ['id' => $secondDriver->id, 'availability_status' => 'Assigned']);

        $this->getJson("/api/v1/admin/drivers/{$firstDriver->id}", $this->adminHeaders())
            ->assertJsonPath('data.assigned_bus', null);
    }

    public function test_assignment_conflicts_return_409_without_mutating_assignments(): void
    {
        $activeBus = Bus::factory()->create(['status' => 'Active']);
        $maintenanceBus = Bus::factory()->create(['status' => 'Maintenance']);
        $inactiveBus = Bus::factory()->create(['status' => 'Inactive']);
        $availableDriver = Driver::factory()->create(['availability_status' => 'Available']);
        $alreadyAssignedDriver = Driver::factory()->create(['availability_status' => 'Assigned']);
        $otherBus = Bus::factory()->create(['status' => 'Active']);
        BusDriverAssignment::create([
            'bus_id' => $otherBus->id,
            'driver_id' => $alreadyAssignedDriver->id,
        ]);

        $this->postJson("/api/v1/admin/buses/{$maintenanceBus->id}/assign-driver", [
            'driver_id' => $availableDriver->id,
        ], $this->adminHeaders())
            ->assertStatus(409)
            ->assertJson([
                'success' => false,
                'message' => 'Only active buses can receive a driver assignment.',
            ]);

        $this->postJson("/api/v1/admin/buses/{$inactiveBus->id}/assign-driver", [
            'driver_id' => $availableDriver->id,
        ], $this->adminHeaders())
            ->assertStatus(409)
            ->assertJsonPath('message', 'Only active buses can receive a driver assignment.');

        $this->postJson("/api/v1/admin/buses/{$activeBus->id}/assign-driver", [
            'driver_id' => $alreadyAssignedDriver->id,
        ], $this->adminHeaders())
            ->assertStatus(409)
            ->assertJson([
                'success' => false,
                'message' => 'Driver is already assigned to another bus.',
            ]);

        foreach (['Leave', 'On Trip', 'Inactive'] as $status) {
            $unavailableDriver = Driver::factory()->create([
                'availability_status' => $status,
            ]);

            $this->postJson("/api/v1/admin/buses/{$activeBus->id}/assign-driver", [
                'driver_id' => $unavailableDriver->id,
            ], $this->adminHeaders())
                ->assertStatus(409)
                ->assertJson([
                    'success' => false,
                    'message' => 'Only available drivers can be assigned.',
                ]);
        }

        // Assign once, then attempt the same driver on the same bus again.
        $this->postJson("/api/v1/admin/buses/{$activeBus->id}/assign-driver", [
            'driver_id' => $availableDriver->id,
        ], $this->adminHeaders())->assertOk();

        $this->postJson("/api/v1/admin/buses/{$activeBus->id}/assign-driver", [
            'driver_id' => $availableDriver->id,
        ], $this->adminHeaders())
            ->assertStatus(409)
            ->assertJson([
                'success' => false,
                'message' => 'Driver is already assigned to this bus.',
            ]);

        $this->assertDatabaseCount('bus_driver_assignments', 2);
        $this->assertDatabaseHas('drivers', ['id' => $availableDriver->id, 'availability_status' => 'Assigned']);
        $this->assertDatabaseHas('drivers', ['id' => $alreadyAssignedDriver->id, 'availability_status' => 'Assigned']);
    }

    public function test_assignment_validates_bus_and_driver_ids(): void
    {
        $bus = Bus::factory()->create(['status' => 'Active']);
        $driver = Driver::factory()->create(['availability_status' => 'Available']);

        $this->postJson('/api/v1/admin/buses/999999/assign-driver', [
            'driver_id' => $driver->id,
        ], $this->adminHeaders())
            ->assertNotFound()
            ->assertJsonPath('message', 'Bus not found.');

        $this->postJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['driver_id']);

        $this->postJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [
            'driver_id' => 999999,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['driver_id']);
    }

    public function test_admin_can_unassign_driver_and_missing_assignment_returns_404(): void
    {
        $bus = Bus::factory()->create(['status' => 'Active']);
        $driver = Driver::factory()->create(['availability_status' => 'Assigned']);
        BusDriverAssignment::create([
            'bus_id' => $bus->id,
            'driver_id' => $driver->id,
        ]);

        $this->deleteJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [], $this->adminHeaders())
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Driver assignment removed successfully.',
                'data' => [
                    'id' => $bus->id,
                    'assigned_driver' => null,
                ],
            ]);

        $this->assertDatabaseMissing('bus_driver_assignments', ['bus_id' => $bus->id]);
        $this->assertDatabaseHas('drivers', ['id' => $driver->id, 'availability_status' => 'Available']);

        $this->deleteJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [], $this->adminHeaders())
            ->assertNotFound()
            ->assertJson([
                'success' => false,
                'message' => 'No driver is assigned to this bus.',
            ]);

        $this->deleteJson('/api/v1/admin/buses/999999/assign-driver', [], $this->adminHeaders())
            ->assertNotFound()
            ->assertJsonPath('message', 'Bus not found.');
    }

    public function test_deactivating_bus_releases_assignment_and_restores_available_driver(): void
    {
        foreach (['Inactive', 'Maintenance'] as $status) {
            $bus = Bus::factory()->create(['status' => 'Active']);
            $driver = Driver::factory()->create(['availability_status' => 'Assigned']);
            BusDriverAssignment::create([
                'bus_id' => $bus->id,
                'driver_id' => $driver->id,
            ]);

            $this->putJson("/api/v1/admin/buses/{$bus->id}", [
                'status' => $status,
            ], $this->adminHeaders())
                ->assertOk()
                ->assertJsonPath('data.status', $status)
                ->assertJsonPath('data.assigned_driver', null);

            $this->assertDatabaseMissing('bus_driver_assignments', ['bus_id' => $bus->id]);
            $this->assertDatabaseHas('drivers', ['id' => $driver->id, 'availability_status' => 'Available']);
        }
    }

    public function test_manual_assigned_status_requires_existing_assignment(): void
    {
        $driver = Driver::factory()->create(['availability_status' => 'Available']);

        $this->putJson("/api/v1/admin/drivers/{$driver->id}", [
            'availability_status' => 'Assigned',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['availability_status'])
            ->assertJsonPath('errors.availability_status.0', 'Assigned status is managed by bus assignment.');

        $this->assertDatabaseHas('drivers', ['id' => $driver->id, 'availability_status' => 'Available']);
    }

    public function test_assignment_changes_do_not_modify_historical_trips(): void
    {
        $bus = Bus::factory()->create(['status' => 'Active']);
        $driver = Driver::factory()->create(['availability_status' => 'Available']);
        $trip = Trip::factory()->create([
            'bus_id' => $bus->id,
            'driver_id' => $driver->id,
            'status' => 'Scheduled',
        ]);
        $before = $trip->fresh()->toArray();

        $this->postJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [
            'driver_id' => $driver->id,
        ], $this->adminHeaders())->assertOk();

        $this->assertSame($before, $trip->fresh()->toArray());

        $this->deleteJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [], $this->adminHeaders())
            ->assertOk();
        $this->assertSame($before, $trip->fresh()->toArray());

        $this->putJson("/api/v1/admin/buses/{$bus->id}", [
            'status' => 'Inactive',
        ], $this->adminHeaders())->assertOk();
        $this->assertSame($before, $trip->fresh()->toArray());
        $this->assertDatabaseHas('trips', ['id' => $trip->id]);

        $this->putJson("/api/v1/admin/drivers/{$driver->id}", [
            'availability_status' => 'Inactive',
        ], $this->adminHeaders())->assertOk();
        $this->assertSame($before, $trip->fresh()->toArray());
        $this->assertDatabaseHas('trips', ['id' => $trip->id]);
    }

    public function test_assignment_endpoints_require_authentication_and_admin_role(): void
    {
        $bus = Bus::factory()->create(['status' => 'Active']);
        $driver = Driver::factory()->create(['availability_status' => 'Available']);

        $this->postJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [
            'driver_id' => $driver->id,
        ])->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);

        $this->deleteJson("/api/v1/admin/buses/{$bus->id}/assign-driver")
            ->assertUnauthorized();

        foreach (['Employee', 'Driver', null] as $roleName) {
            $headers = $this->bearerHeaders($this->userWithRole($roleName));

            $this->postJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [
                'driver_id' => $driver->id,
            ], $headers)
                ->assertForbidden()
                ->assertExactJson([
                    'success' => false,
                    'message' => 'Forbidden.',
                    'errors' => null,
                    'data' => null,
                ]);

            $this->deleteJson("/api/v1/admin/buses/{$bus->id}/assign-driver", [], $headers)
                ->assertForbidden()
                ->assertExactJson([
                    'success' => false,
                    'message' => 'Forbidden.',
                    'errors' => null,
                    'data' => null,
                ]);
        }

        $this->assertDatabaseCount('bus_driver_assignments', 0);
        $this->assertDatabaseHas('drivers', ['id' => $driver->id, 'availability_status' => 'Available']);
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
