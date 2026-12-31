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

class BusManagementTest extends TestCase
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

    public function test_admin_can_list_buses_with_assignment_payload(): void
    {
        $assignedBus = Bus::factory()->create([
            'bus_number' => 'TS-ADMIN-01',
            'capacity' => 40,
            'status' => 'Active',
        ]);
        $plainBus = Bus::factory()->create([
            'bus_number' => 'TS-ADMIN-02',
            'status' => 'Maintenance',
        ]);
        $driver = Driver::factory()->create([
            'driver_code' => 'DRV-ADMIN-01',
            'availability_status' => 'Assigned',
        ]);
        BusDriverAssignment::create([
            'bus_id' => $assignedBus->id,
            'driver_id' => $driver->id,
        ]);

        $response = $this->getJson('/api/v1/admin/buses', $this->adminHeaders());

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Buses retrieved successfully.',
            ])
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $assignedBus->id)
            ->assertJsonPath('data.0.assigned_driver.id', $driver->id)
            ->assertJsonPath('data.0.assigned_driver.driver_code', 'DRV-ADMIN-01')
            ->assertJsonPath('data.0.assigned_driver.user.id', $driver->user_id)
            ->assertJsonPath('data.1.id', $plainBus->id)
            ->assertJsonPath('data.1.assigned_driver', null)
            ->assertJsonMissingPath('data.0.assigned_driver.user.password');

        $this->assertStringNotContainsString('$2y$', $response->getContent());
    }

    public function test_admin_can_view_single_bus_and_missing_bus_returns_404(): void
    {
        $bus = Bus::factory()->create(['bus_number' => 'TS-SHOW-01']);

        $this->getJson("/api/v1/admin/buses/{$bus->id}", $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('data.id', $bus->id)
            ->assertJsonPath('data.bus_number', 'TS-SHOW-01')
            ->assertJsonPath('data.assigned_driver', null);

        $this->getJson('/api/v1/admin/buses/999999', $this->adminHeaders())
            ->assertNotFound()
            ->assertExactJson([
                'success' => false,
                'message' => 'Bus not found.',
                'errors' => null,
                'data' => null,
            ]);
    }

    public function test_admin_can_create_bus_with_defaults_and_trimmed_values(): void
    {
        $response = $this->postJson('/api/v1/admin/buses', [
            'bus_number' => '  TS-NEW-01  ',
            'bus_name' => '  Morning Express  ',
            'capacity' => 45,
            'bus_type' => '  AC Seater  ',
        ], $this->adminHeaders());

        $response->assertCreated()
            ->assertJson([
                'success' => true,
                'message' => 'Bus created successfully.',
                'data' => [
                    'bus_number' => 'TS-NEW-01',
                    'bus_name' => 'Morning Express',
                    'capacity' => 45,
                    'bus_type' => 'AC Seater',
                    'status' => 'Active',
                    'assigned_driver' => null,
                ],
            ]);

        $this->assertDatabaseHas('buses', [
            'bus_number' => 'TS-NEW-01',
            'capacity' => 45,
            'status' => 'Active',
        ]);
    }

    public function test_create_bus_validates_required_unique_and_capacity_fields(): void
    {
        Bus::factory()->create(['bus_number' => 'TS-EXISTING-01']);

        $this->postJson('/api/v1/admin/buses', [], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonValidationErrors(['bus_number', 'capacity']);

        foreach ([0, -5, 'abc', 10.5] as $invalidCapacity) {
            $this->postJson('/api/v1/admin/buses', [
                'bus_number' => 'TS-CAP-'.md5((string) $invalidCapacity),
                'capacity' => $invalidCapacity,
            ], $this->adminHeaders())
                ->assertUnprocessable()
                ->assertJsonValidationErrors(['capacity']);
        }

        $this->postJson('/api/v1/admin/buses', [
            'bus_number' => 'TS-EXISTING-01',
            'capacity' => 40,
            'status' => 'Broken',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['bus_number', 'status']);

        $this->assertDatabaseCount('buses', 1);
    }

    public function test_admin_can_update_bus_and_unknown_fields_are_rejected(): void
    {
        $bus = Bus::factory()->create([
            'bus_number' => 'TS-UPD-01',
            'capacity' => 30,
            'status' => 'Active',
        ]);
        $other = Bus::factory()->create(['bus_number' => 'TS-UPD-02']);

        $this->putJson("/api/v1/admin/buses/{$bus->id}", [
            'bus_number' => '  TS-UPD-01A  ',
            'bus_name' => 'Updated Bus',
            'capacity' => 50,
            'bus_type' => 'AC Sleeper',
            'status' => 'Maintenance',
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Bus updated successfully.',
                'data' => [
                    'id' => $bus->id,
                    'bus_number' => 'TS-UPD-01A',
                    'bus_name' => 'Updated Bus',
                    'capacity' => 50,
                    'bus_type' => 'AC Sleeper',
                    'status' => 'Maintenance',
                ],
            ]);

        $this->putJson("/api/v1/admin/buses/{$bus->id}", [
            'bus_number' => $other->bus_number,
            'capacity' => 0,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['bus_number', 'capacity']);

        $this->putJson("/api/v1/admin/buses/{$bus->id}", [
            'driver_id' => 1,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['driver_id']);

        $this->putJson('/api/v1/admin/buses/999999', [
            'bus_name' => 'Missing',
        ], $this->adminHeaders())
            ->assertNotFound()
            ->assertJsonPath('message', 'Bus not found.');
    }

    public function test_admin_can_delete_unreferenced_bus_but_conflicts_are_rejected(): void
    {
        $bus = Bus::factory()->create(['bus_number' => 'TS-DEL-01']);

        $this->deleteJson("/api/v1/admin/buses/{$bus->id}", [], $this->adminHeaders())
            ->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Bus deleted successfully.',
                'data' => null,
            ]);

        $this->assertDatabaseMissing('buses', ['id' => $bus->id]);

        $this->deleteJson('/api/v1/admin/buses/999999', [], $this->adminHeaders())
            ->assertNotFound()
            ->assertJsonPath('message', 'Bus not found.');

        $busWithTrip = Bus::factory()->create();
        $driverWithTrip = Driver::factory()->create();
        Trip::factory()->create([
            'bus_id' => $busWithTrip->id,
            'driver_id' => $driverWithTrip->id,
        ]);

        $this->deleteJson("/api/v1/admin/buses/{$busWithTrip->id}", [], $this->adminHeaders())
            ->assertStatus(409)
            ->assertJson([
                'success' => false,
                'message' => 'Bus cannot be deleted because it has associated trips. Deactivate the bus instead.',
            ]);
        $this->assertDatabaseHas('buses', ['id' => $busWithTrip->id]);

        $assignedBus = Bus::factory()->create();
        $assignedDriver = Driver::factory()->create(['availability_status' => 'Assigned']);
        BusDriverAssignment::create([
            'bus_id' => $assignedBus->id,
            'driver_id' => $assignedDriver->id,
        ]);

        $this->deleteJson("/api/v1/admin/buses/{$assignedBus->id}", [], $this->adminHeaders())
            ->assertStatus(409)
            ->assertJson([
                'success' => false,
                'message' => 'Bus cannot be deleted while a driver is assigned. Remove the assignment first.',
            ]);
        $this->assertDatabaseHas('buses', ['id' => $assignedBus->id]);
    }

    public function test_bus_admin_routes_require_authentication_and_admin_role(): void
    {
        $bus = Bus::factory()->create();
        $requests = [
            ['GET', '/api/v1/admin/buses'],
            ['GET', "/api/v1/admin/buses/{$bus->id}"],
            ['POST', '/api/v1/admin/buses'],
            ['PUT', "/api/v1/admin/buses/{$bus->id}"],
            ['DELETE', "/api/v1/admin/buses/{$bus->id}"],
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

    public function test_public_bus_endpoints_remain_available_without_authentication(): void
    {
        $bus = Bus::factory()->create(['bus_number' => 'TS-PUBLIC-01', 'capacity' => 40]);

        $this->getJson('/api/v1/buses')
            ->assertOk()
            ->assertJsonPath('data.0.bus_number', 'TS-PUBLIC-01')
            ->assertJsonMissingPath('data.0.assigned_driver');

        $this->getJson("/api/v1/buses/{$bus->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $bus->id)
            ->assertJsonMissingPath('data.assigned_driver');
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
