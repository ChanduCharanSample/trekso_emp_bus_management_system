<?php

namespace Tests\Feature\Api\V1;

use App\Models\Role;
use App\Models\Route;
use App\Models\RouteStop;
use App\Models\Stop;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class RouteManagementTest extends TestCase
{
    use RefreshDatabase;

    private const PASSWORD = 'Synthetic@12345';

    private ?User $admin = null;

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

    public function test_admin_can_create_route_with_trimmed_values_and_defaults(): void
    {
        $response = $this->postJson('/api/v1/admin/routes', [
            'route_name' => '  Vijayawada to College  ',
            'route_code' => '  vja001  ',
            'start_location' => '  Vijayawada  ',
            'end_location' => '  College Campus  ',
            'description' => '  Morning staff route  ',
        ], $this->adminHeaders());

        $response->assertCreated()
            ->assertJson([
                'success' => true,
                'message' => 'Route created successfully.',
                'data' => [
                    'route_name' => 'Vijayawada to College',
                    'route_code' => 'VJA001',
                    'start_location' => 'Vijayawada',
                    'end_location' => 'College Campus',
                    'description' => 'Morning staff route',
                    'status' => 'Active',
                    'stops_count' => 0,
                    'trips_count' => 0,
                    'stops' => [],
                ],
            ]);

        $this->assertDatabaseHas('routes', [
            'route_code' => 'VJA001',
            'route_name' => 'Vijayawada to College',
            'status' => 'Active',
        ]);
    }

    public function test_create_route_validates_required_fields_status_and_duration(): void
    {
        $this->postJson('/api/v1/admin/routes', [], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonValidationErrors([
                'route_name',
                'route_code',
                'start_location',
                'end_location',
            ]);

        $this->postJson('/api/v1/admin/routes', [
            'route_name' => 'Invalid Route',
            'route_code' => 'INV-1',
            'start_location' => 'A',
            'end_location' => 'B',
            'status' => 'Paused',
            'estimated_duration' => 0,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['status', 'estimated_duration']);

        $this->assertDatabaseCount('routes', 0);
    }

    public function test_create_route_rejects_duplicate_route_code_case_insensitively(): void
    {
        Route::factory()->create(['route_code' => 'RT-DUP-01']);

        $this->postJson('/api/v1/admin/routes', [
            'route_name' => 'Duplicate Route',
            'route_code' => 'rt-dup-01',
            'start_location' => 'Hyderabad',
            'end_location' => 'Vijayawada',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['route_code']);

        $this->assertDatabaseCount('routes', 1);
    }

    public function test_admin_can_list_routes_with_ordered_stops_and_counts(): void
    {
        $firstRoute = Route::factory()->create([
            'route_name' => 'First Route',
            'route_code' => 'RT-FIRST',
        ]);
        $secondRoute = Route::factory()->create([
            'route_name' => 'Second Route',
            'route_code' => 'RT-SECOND',
        ]);

        $stopOne = Stop::factory()->create(['stop_name' => 'Stop One']);
        $stopTwo = Stop::factory()->create(['stop_name' => 'Stop Two']);

        RouteStop::create([
            'route_id' => $firstRoute->id,
            'stop_id' => $stopTwo->id,
            'stop_order' => 2,
            'is_pickup_point' => false,
            'is_drop_point' => true,
        ]);
        RouteStop::create([
            'route_id' => $firstRoute->id,
            'stop_id' => $stopOne->id,
            'stop_order' => 1,
            'is_pickup_point' => true,
            'is_drop_point' => false,
        ]);
        Trip::factory()->create(['route_id' => $firstRoute->id]);

        $response = $this->getJson('/api/v1/admin/routes', $this->adminHeaders());

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Routes retrieved successfully.',
            ])
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $firstRoute->id)
            ->assertJsonPath('data.0.route_code', 'RT-FIRST')
            ->assertJsonPath('data.0.stops_count', 2)
            ->assertJsonPath('data.0.trips_count', 1)
            ->assertJsonPath('data.0.stops.0.stop_order', 1)
            ->assertJsonPath('data.0.stops.0.stop_name', 'Stop One')
            ->assertJsonPath('data.0.stops.0.is_pickup_point', true)
            ->assertJsonPath('data.0.stops.0.is_drop_point', false)
            ->assertJsonPath('data.0.stops.1.stop_order', 2)
            ->assertJsonPath('data.0.stops.1.stop_name', 'Stop Two')
            ->assertJsonPath('data.1.id', $secondRoute->id)
            ->assertJsonPath('data.1.stops', []);
    }

    public function test_admin_can_view_single_route_and_missing_route_returns_404(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-SHOW']);
        $stop = Stop::factory()->create(['stop_name' => 'Show Stop']);
        RouteStop::create([
            'route_id' => $route->id,
            'stop_id' => $stop->id,
            'stop_order' => 1,
            'is_pickup_point' => true,
            'is_drop_point' => true,
        ]);

        $this->getJson("/api/v1/admin/routes/{$route->id}", $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('message', 'Route retrieved successfully.')
            ->assertJsonPath('data.id', $route->id)
            ->assertJsonPath('data.route_code', 'RT-SHOW')
            ->assertJsonPath('data.stops.0.stop_name', 'Show Stop')
            ->assertJsonPath('data.stops.0.stop_order', 1);

        $this->getJson('/api/v1/admin/routes/999999', $this->adminHeaders())
            ->assertNotFound()
            ->assertExactJson([
                'success' => false,
                'message' => 'Route not found.',
                'errors' => null,
                'data' => null,
            ]);
    }

    public function test_admin_can_update_route_and_unknown_or_duplicate_fields_are_rejected(): void
    {
        $route = Route::factory()->create([
            'route_name' => 'Old Route',
            'route_code' => 'RT-OLD',
            'start_location' => 'Old Start',
            'end_location' => 'Old End',
            'status' => 'Active',
        ]);
        $other = Route::factory()->create(['route_code' => 'RT-OTHER']);

        $this->putJson("/api/v1/admin/routes/{$route->id}", [
            'route_name' => '  Updated Route  ',
            'route_code' => '  rt-new  ',
            'start_location' => '  New Start  ',
            'end_location' => '  New End  ',
            'description' => '  Updated description  ',
            'status' => 'inactive',
            'estimated_duration' => 120,
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('message', 'Route updated successfully.')
            ->assertJsonPath('data.id', $route->id)
            ->assertJsonPath('data.route_name', 'Updated Route')
            ->assertJsonPath('data.route_code', 'RT-NEW')
            ->assertJsonPath('data.start_location', 'New Start')
            ->assertJsonPath('data.end_location', 'New End')
            ->assertJsonPath('data.description', 'Updated description')
            ->assertJsonPath('data.status', 'Inactive')
            ->assertJsonPath('data.estimated_duration', 120);

        $this->putJson("/api/v1/admin/routes/{$route->id}", [
            'route_code' => $other->route_code,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['route_code']);

        $this->putJson("/api/v1/admin/routes/{$route->id}", [
            'route_name' => 'Nope',
            'unexpected' => 'value',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['unexpected']);

        $this->putJson('/api/v1/admin/routes/999999', [
            'route_name' => 'Missing',
        ], $this->adminHeaders())
            ->assertNotFound();
    }

    public function test_admin_can_deactivate_and_activate_route(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-STATUS', 'status' => 'Active']);

        $this->patchJson("/api/v1/admin/routes/{$route->id}/status", [
            'status' => 'Inactive',
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('message', 'Route deactivated successfully.')
            ->assertJsonPath('data.status', 'Inactive');

        $this->assertDatabaseHas('routes', ['id' => $route->id, 'status' => 'Inactive']);

        $this->patchJson("/api/v1/admin/routes/{$route->id}/status", [
            'status' => 'active',
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('message', 'Route activated successfully.')
            ->assertJsonPath('data.status', 'Active');

        $this->assertDatabaseHas('routes', ['id' => $route->id, 'status' => 'Active']);

        $this->patchJson("/api/v1/admin/routes/{$route->id}/status", [
            'status' => 'Paused',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['status']);

        $this->patchJson('/api/v1/admin/routes/999999/status', [
            'status' => 'Inactive',
        ], $this->adminHeaders())
            ->assertNotFound();
    }

    public function test_route_endpoints_require_authentication_and_admin_role(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-SECURE']);
        $employee = $this->createUserWithRole('employee.routes@example.com', 'Employee');
        $driver = $this->createUserWithRole('driver.routes@example.com', 'Driver');

        $this->getJson('/api/v1/admin/routes')
            ->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);

        $this->postJson('/api/v1/admin/routes', [
            'route_name' => 'Unauthorized',
            'route_code' => 'RT-NOAUTH',
            'start_location' => 'A',
            'end_location' => 'B',
        ])->assertUnauthorized();

        foreach ([$employee, $driver] as $user) {
            $headers = $this->bearerHeaders($user);

            $this->getJson('/api/v1/admin/routes', $headers)->assertForbidden();
            $this->postJson('/api/v1/admin/routes', [
                'route_name' => 'Forbidden',
                'route_code' => 'RT-FORBIDDEN',
                'start_location' => 'A',
                'end_location' => 'B',
            ], $headers)->assertForbidden();
            $this->getJson("/api/v1/admin/routes/{$route->id}", $headers)->assertForbidden();
            $this->putJson("/api/v1/admin/routes/{$route->id}", [
                'route_name' => 'Forbidden Update',
            ], $headers)->assertForbidden();
            $this->patchJson("/api/v1/admin/routes/{$route->id}/status", [
                'status' => 'Inactive',
            ], $headers)->assertForbidden();
            $this->getJson("/api/v1/admin/routes/{$route->id}/stops", $headers)->assertForbidden();
        }

        $this->assertDatabaseMissing('routes', ['route_code' => 'RT-FORBIDDEN']);
        $this->assertDatabaseHas('routes', ['id' => $route->id, 'status' => 'Active']);
    }

    private function createUserWithRole(string $email, string $roleName): User
    {
        $user = User::factory()->create([
            'name' => $roleName.' User',
            'email' => $email,
            'password' => Hash::make(self::PASSWORD),
            'status' => 'Active',
        ]);

        $role = Role::where('name', $roleName)->firstOrFail();
        $user->roles()->attach($role->id);

        return $user;
    }

    /**
     * @return array<string, string>
     */
    private function adminHeaders(): array
    {
        $this->admin ??= $this->createUserWithRole('admin.routes@example.com', 'Admin');

        return $this->bearerHeaders($this->admin);
    }

    /**
     * @return array<string, string>
     */
    private function bearerHeaders(User $user): array
    {
        $this->app['auth']->forgetGuards();

        return [
            'Authorization' => 'Bearer '.$user->createToken('test-token')->plainTextToken,
        ];
    }
}
