<?php

namespace Tests\Feature\Api\V1;

use App\Models\BoardingRecord;
use App\Models\Booking;
use App\Models\Bus;
use App\Models\Driver;
use App\Models\Employee;
use App\Models\Role;
use App\Models\Route;
use App\Models\RouteStop;
use App\Models\Stop;
use App\Models\Trip;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class RouteStopManagementTest extends TestCase
{
    use RefreshDatabase;

    private const PASSWORD = 'Synthetic@12345';

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        foreach (['Admin', 'Employee', 'Driver'] as $roleName) {
            Role::firstOrCreate(
                ['name' => $roleName],
                ['description' => $roleName.' role'],
            );
        }

        $this->admin = $this->createUserWithRole('admin.stops@example.com', 'Admin');
    }

    public function test_admin_can_add_multiple_stops_and_list_them_in_sequence(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-STOPS']);

        $first = $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_name' => '  Vijayawada Bus Stand  ',
            'address' => '  Pandit Nehru Bus Station  ',
            'is_pickup_point' => true,
            'is_drop_point' => false,
        ], $this->adminHeaders());

        $first->assertCreated()
            ->assertJsonPath('message', 'Stop added to route successfully.')
            ->assertJsonPath('data.stop_name', 'Vijayawada Bus Stand')
            ->assertJsonPath('data.address', 'Pandit Nehru Bus Station')
            ->assertJsonPath('data.stop_order', 1)
            ->assertJsonPath('data.is_pickup_point', true)
            ->assertJsonPath('data.is_drop_point', false);

        $second = $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_name' => 'Benz Circle',
            'address' => 'Benz Circle, Vijayawada',
            'stop_order' => 2,
            'is_pickup_point' => false,
            'is_drop_point' => true,
        ], $this->adminHeaders());

        $second->assertCreated()
            ->assertJsonPath('data.stop_order', 2)
            ->assertJsonPath('data.is_pickup_point', false)
            ->assertJsonPath('data.is_drop_point', true);

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_name' => 'Guntur Bus Stand',
            'address' => 'NTR Bus Station, Guntur',
        ], $this->adminHeaders())
            ->assertCreated()
            ->assertJsonPath('data.stop_order', 3)
            ->assertJsonPath('data.is_pickup_point', true)
            ->assertJsonPath('data.is_drop_point', true);

        $this->getJson("/api/v1/admin/routes/{$route->id}/stops", $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('message', 'Route stops retrieved successfully.')
            ->assertJsonCount(3, 'data')
            ->assertJsonPath('data.0.stop_name', 'Vijayawada Bus Stand')
            ->assertJsonPath('data.0.stop_order', 1)
            ->assertJsonPath('data.1.stop_name', 'Benz Circle')
            ->assertJsonPath('data.1.stop_order', 2)
            ->assertJsonPath('data.2.stop_name', 'Guntur Bus Stand')
            ->assertJsonPath('data.2.stop_order', 3);

        $this->assertDatabaseCount('route_stops', 3);
    }

    public function test_adding_the_same_stop_twice_to_a_route_is_rejected(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-DUP-STOP']);

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_name' => 'Ameerpet Metro Station',
            'address' => 'Ameerpet, Hyderabad',
        ], $this->adminHeaders())->assertCreated();

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_name' => '  ameerpet metro station  ',
            'address' => 'Ameerpet, Hyderabad',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stop_name']);

        $this->assertDatabaseCount('stops', 1);
        $this->assertDatabaseCount('route_stops', 1);

        $existingStop = Stop::factory()->create(['stop_name' => 'Suryapet Bus Stand']);
        $otherRoute = Route::factory()->create(['route_code' => 'RT-OTHER-STOP']);

        $this->postJson("/api/v1/admin/routes/{$otherRoute->id}/stops", [
            'stop_id' => $existingStop->id,
            'stop_order' => 1,
        ], $this->adminHeaders())->assertCreated();

        $this->postJson("/api/v1/admin/routes/{$otherRoute->id}/stops", [
            'stop_id' => $existingStop->id,
            'stop_order' => 2,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stop_id']);

        $this->assertDatabaseCount('route_stops', 2);
    }

    public function test_adding_a_stop_with_duplicate_or_invalid_sequence_is_rejected(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-ORDER']);

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_name' => 'First Stop',
            'address' => 'First Address',
            'stop_order' => 1,
        ], $this->adminHeaders())->assertCreated();

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_name' => 'Second Stop',
            'address' => 'Second Address',
            'stop_order' => 1,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stop_order']);

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_name' => 'Score Gap Stop',
            'address' => 'Some Address',
            'stop_order' => 5,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stop_order']);

        foreach ([0, -1, 'abc'] as $invalidOrder) {
            $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
                'stop_name' => 'Invalid Order Stop '.md5((string) $invalidOrder),
                'address' => 'Some Address',
                'stop_order' => $invalidOrder,
            ], $this->adminHeaders())
                ->assertUnprocessable()
                ->assertJsonValidationErrors(['stop_order']);
        }

        $this->assertDatabaseCount('route_stops', 1);
    }

    public function test_invalid_stop_references_and_missing_resources_are_handled(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-REF']);

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_id' => 999999,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stop_id']);

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stop_name', 'address']);

        $this->postJson('/api/v1/admin/routes/999999/stops', [
            'stop_name' => 'Nowhere',
            'address' => 'Nowhere',
        ], $this->adminHeaders())->assertNotFound();

        $this->getJson('/api/v1/admin/routes/999999/stops', $this->adminHeaders())
            ->assertNotFound();

        $this->assertDatabaseCount('route_stops', 0);
    }

    public function test_admin_can_attach_existing_stop_without_duplicating_master_record(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-ATTACH']);
        $otherRoute = Route::factory()->create(['route_code' => 'RT-ATTACH-2']);
        $stop = Stop::factory()->create(['stop_name' => 'Shared Stop']);

        $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
            'stop_id' => $stop->id,
            'stop_order' => 1,
            'is_pickup_point' => false,
            'is_drop_point' => false,
        ], $this->adminHeaders())
            ->assertCreated()
            ->assertJsonPath('data.id', $stop->id)
            ->assertJsonPath('data.is_pickup_point', false)
            ->assertJsonPath('data.is_drop_point', false);

        $this->postJson("/api/v1/admin/routes/{$otherRoute->id}/stops", [
            'stop_id' => $stop->id,
        ], $this->adminHeaders())->assertCreated();

        $this->assertDatabaseCount('stops', 1);
        $this->assertDatabaseCount('route_stops', 2);
    }

    public function test_updating_stop_sequence_reorders_stops_contiguously_and_validates_bounds(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-REORDER']);
        [$first, $second, $third] = $this->seedThreeStops($route);

        $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$first->id}", [
            'stop_order' => 3,
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('message', 'Stop updated successfully.')
            ->assertJsonPath('data.stop_order', 3);

        $ordered = $this->orderedStops($route);
        $this->assertSame(
            [
                ['id' => $second->id, 'stop_order' => 1],
                ['id' => $third->id, 'stop_order' => 2],
                ['id' => $first->id, 'stop_order' => 3],
            ],
            $ordered,
        );

        $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$first->id}", [
            'stop_order' => 1,
        ], $this->adminHeaders())->assertOk();

        $this->assertSame(
            [
                ['id' => $first->id, 'stop_order' => 1],
                ['id' => $second->id, 'stop_order' => 2],
                ['id' => $third->id, 'stop_order' => 3],
            ],
            $this->orderedStops($route),
        );

        foreach ([0, -2, 4, 'abc'] as $invalidOrder) {
            $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$first->id}", [
                'stop_order' => $invalidOrder,
            ], $this->adminHeaders())
                ->assertUnprocessable()
                ->assertJsonValidationErrors(['stop_order']);
        }

        $this->assertSame(
            [
                ['id' => $first->id, 'stop_order' => 1],
                ['id' => $second->id, 'stop_order' => 2],
                ['id' => $third->id, 'stop_order' => 3],
            ],
            $this->orderedStops($route),
        );
    }

    public function test_admin_can_update_stop_details_and_pickup_drop_flags(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-UPD-STOP']);
        [$first, $second] = $this->seedThreeStops($route);

        $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$first->id}", [
            'stop_name' => '  Renamed Stop  ',
            'address' => '  Renamed Address  ',
            'stop_order' => 2,
            'is_pickup_point' => false,
            'is_drop_point' => true,
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('data.stop_name', 'Renamed Stop')
            ->assertJsonPath('data.address', 'Renamed Address')
            ->assertJsonPath('data.stop_order', 2)
            ->assertJsonPath('data.is_pickup_point', false)
            ->assertJsonPath('data.is_drop_point', true);

        $this->assertDatabaseHas('stops', [
            'id' => $first->id,
            'stop_name' => 'Renamed Stop',
            'address' => 'Renamed Address',
        ]);
        $this->assertDatabaseHas('route_stops', [
            'route_id' => $route->id,
            'stop_id' => $first->id,
            'stop_order' => 2,
            'is_pickup_point' => false,
            'is_drop_point' => true,
        ]);

        $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$first->id}", [
            'stop_name' => $second->stop_name,
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stop_name']);

        $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$first->id}", [
            'stop_name' => '',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['stop_name']);

        $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$first->id}", [
            'stop_name' => 'Valid',
            'unexpected' => 'value',
        ], $this->adminHeaders())
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['unexpected']);
    }

    public function test_cannot_modify_or_delete_a_stop_that_belongs_to_another_route(): void
    {
        $routeA = Route::factory()->create(['route_code' => 'RT-A']);
        $routeB = Route::factory()->create(['route_code' => 'RT-B']);
        [$stopA] = $this->seedThreeStops($routeA);
        [$stopB] = $this->seedThreeStops($routeB);

        $originalName = $stopB->stop_name;

        $this->putJson("/api/v1/admin/routes/{$routeA->id}/stops/{$stopB->id}", [
            'stop_name' => 'Hijacked Stop',
            'is_pickup_point' => false,
        ], $this->adminHeaders())
            ->assertNotFound()
            ->assertJsonPath('message', 'Stop not found on this route.');

        $this->deleteJson("/api/v1/admin/routes/{$routeA->id}/stops/{$stopB->id}", [], $this->adminHeaders())
            ->assertNotFound()
            ->assertJsonPath('message', 'Stop not found on this route.');

        $this->assertDatabaseHas('stops', ['id' => $stopB->id, 'stop_name' => $originalName]);
        $this->assertDatabaseHas('route_stops', [
            'route_id' => $routeB->id,
            'stop_id' => $stopB->id,
            'stop_order' => 1,
        ]);
        $this->assertDatabaseMissing('route_stops', [
            'route_id' => $routeA->id,
            'stop_id' => $stopB->id,
        ]);
    }

    public function test_admin_can_remove_unreferenced_stop_safely_and_sequence_is_reindexed(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-DELETE']);
        [$first, $second, $third] = $this->seedThreeStops($route);

        $this->deleteJson("/api/v1/admin/routes/{$route->id}/stops/{$second->id}", [], $this->adminHeaders())
            ->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Stop removed from route successfully.',
                'data' => null,
            ]);

        $this->assertDatabaseMissing('route_stops', [
            'route_id' => $route->id,
            'stop_id' => $second->id,
        ]);
        $this->assertDatabaseHas('stops', ['id' => $second->id]);

        $this->assertSame(
            [
                ['id' => $first->id, 'stop_order' => 1],
                ['id' => $third->id, 'stop_order' => 2],
            ],
            $this->orderedStops($route),
        );

        $this->deleteJson("/api/v1/admin/routes/{$route->id}/stops/{$second->id}", [], $this->adminHeaders())
            ->assertNotFound();
    }

    public function test_removing_stop_referenced_by_booking_or_boarding_history_returns_conflict_and_preserves_history(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-HISTORY']);
        $pickup = Stop::factory()->create(['stop_name' => 'History Pickup']);
        $drop = Stop::factory()->create(['stop_name' => 'History Drop']);

        RouteStop::create([
            'route_id' => $route->id,
            'stop_id' => $pickup->id,
            'stop_order' => 1,
            'is_pickup_point' => true,
            'is_drop_point' => true,
        ]);
        RouteStop::create([
            'route_id' => $route->id,
            'stop_id' => $drop->id,
            'stop_order' => 2,
            'is_pickup_point' => true,
            'is_drop_point' => true,
        ]);

        $employee = Employee::factory()->create();
        $trip = Trip::factory()->create([
            'route_id' => $route->id,
            'bus_id' => Bus::factory(),
            'driver_id' => Driver::factory(),
        ]);
        $booking = Booking::factory()->create([
            'employee_id' => $employee->id,
            'trip_id' => $trip->id,
            'pickup_stop_id' => $pickup->id,
            'drop_stop_id' => $drop->id,
        ]);
        $boardingRecord = BoardingRecord::factory()->create([
            'booking_id' => $booking->id,
            'boarding_stop_id' => $pickup->id,
            'drop_stop_id' => $drop->id,
        ]);

        foreach ([$pickup, $drop] as $referencedStop) {
            $this->deleteJson(
                "/api/v1/admin/routes/{$route->id}/stops/{$referencedStop->id}",
                [],
                $this->adminHeaders()
            )->assertConflict()
                ->assertJson([
                    'success' => false,
                    'message' => 'Stop cannot be removed because it is referenced by existing bookings or boarding records on this route. Mark it as unavailable for pickup and drop instead.',
                    'data' => null,
                ]);
        }

        $this->assertDatabaseCount('route_stops', 2);
        $this->assertDatabaseHas('bookings', [
            'id' => $booking->id,
            'pickup_stop_id' => $pickup->id,
            'drop_stop_id' => $drop->id,
        ]);
        $this->assertDatabaseHas('boarding_records', [
            'id' => $boardingRecord->id,
            'boarding_stop_id' => $pickup->id,
            'drop_stop_id' => $drop->id,
        ]);
        $this->assertDatabaseHas('trips', ['id' => $trip->id]);

        // Safe alternative: keep the stop and disable pickup/drop availability.
        $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$pickup->id}", [
            'is_pickup_point' => false,
            'is_drop_point' => false,
        ], $this->adminHeaders())
            ->assertOk()
            ->assertJsonPath('data.is_pickup_point', false)
            ->assertJsonPath('data.is_drop_point', false);

        $this->assertDatabaseHas('route_stops', [
            'route_id' => $route->id,
            'stop_id' => $pickup->id,
            'is_pickup_point' => false,
            'is_drop_point' => false,
        ]);
    }

    public function test_stop_endpoints_require_authentication_and_admin_role(): void
    {
        $route = Route::factory()->create(['route_code' => 'RT-STOP-SECURE']);
        [$stop] = $this->seedThreeStops($route);
        $employee = $this->createUserWithRole('employee.stops@example.com', 'Employee');
        $driver = $this->createUserWithRole('driver.stops@example.com', 'Driver');

        $this->getJson("/api/v1/admin/routes/{$route->id}/stops")->assertUnauthorized();

        foreach ([$employee, $driver] as $user) {
            $headers = $this->bearerHeaders($user);

            $this->getJson("/api/v1/admin/routes/{$route->id}/stops", $headers)->assertForbidden();
            $this->postJson("/api/v1/admin/routes/{$route->id}/stops", [
                'stop_name' => 'Forbidden',
                'address' => 'Forbidden',
            ], $headers)->assertForbidden();
            $this->putJson("/api/v1/admin/routes/{$route->id}/stops/{$stop->id}", [
                'stop_order' => 1,
            ], $headers)->assertForbidden();
            $this->deleteJson("/api/v1/admin/routes/{$route->id}/stops/{$stop->id}", [], $headers)
                ->assertForbidden();
        }

        $this->assertDatabaseCount('route_stops', 3);
    }

    /**
     * @return array<int, Stop>
     */
    private function seedThreeStops(Route $route): array
    {
        $stops = [];

        foreach ([1, 2, 3] as $order) {
            $stop = Stop::factory()->create(['stop_name' => 'Route '.$route->id.' Stop '.$order]);
            RouteStop::create([
                'route_id' => $route->id,
                'stop_id' => $stop->id,
                'stop_order' => $order,
                'is_pickup_point' => true,
                'is_drop_point' => true,
            ]);
            $stops[] = $stop;
        }

        return $stops;
    }

    /**
     * @return array<int, array{id: int, stop_order: int}>
     */
    private function orderedStops(Route $route): array
    {
        return RouteStop::where('route_id', $route->id)
            ->orderBy('stop_order')
            ->get()
            ->map(fn (RouteStop $routeStop): array => [
                'id' => (int) $routeStop->stop_id,
                'stop_order' => (int) $routeStop->stop_order,
            ])
            ->all();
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
