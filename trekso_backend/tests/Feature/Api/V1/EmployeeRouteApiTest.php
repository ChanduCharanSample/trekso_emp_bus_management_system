<?php

namespace Tests\Feature\Api\V1;

use App\Models\Role;
use App\Models\Route;
use App\Models\RouteStop;
use App\Models\Stop;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class EmployeeRouteApiTest extends TestCase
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

    public function test_employee_can_fetch_only_active_routes_with_ordered_stops(): void
    {
        $activeRoute = Route::factory()->create([
            'route_name' => 'Vijayawada to College',
            'route_code' => 'VJA001',
            'start_location' => 'Vijayawada',
            'end_location' => 'College',
            'status' => 'Active',
        ]);
        $emptyActiveRoute = Route::factory()->create([
            'route_name' => 'Empty Active Route',
            'route_code' => 'EMP002',
            'status' => 'Active',
        ]);
        Route::factory()->create([
            'route_name' => 'Inactive Route',
            'route_code' => 'INA003',
            'status' => 'Inactive',
        ]);

        $secondStop = Stop::factory()->create([
            'stop_name' => 'Benz Circle',
            'address' => 'Benz Circle, Vijayawada',
        ]);
        $firstStop = Stop::factory()->create([
            'stop_name' => 'Vijayawada Bus Stand',
            'address' => 'Pandit Nehru Bus Station',
        ]);

        RouteStop::create([
            'route_id' => $activeRoute->id,
            'stop_id' => $secondStop->id,
            'stop_order' => 2,
            'is_pickup_point' => false,
            'is_drop_point' => true,
        ]);
        RouteStop::create([
            'route_id' => $activeRoute->id,
            'stop_id' => $firstStop->id,
            'stop_order' => 1,
            'is_pickup_point' => true,
            'is_drop_point' => false,
        ]);

        $employee = $this->createUserWithRole('employee.routes.list@example.com', 'Employee');

        $response = $this->getJson('/api/v1/employee/routes', $this->bearerHeaders($employee));

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Available routes fetched successfully',
            ])
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $activeRoute->id)
            ->assertJsonPath('data.0.route_name', 'Vijayawada to College')
            ->assertJsonPath('data.0.route_code', 'VJA001')
            ->assertJsonPath('data.0.start_location', 'Vijayawada')
            ->assertJsonPath('data.0.end_location', 'College')
            ->assertJsonPath('data.0.status', 'active')
            ->assertJsonPath('data.0.stops.0.stop_name', 'Vijayawada Bus Stand')
            ->assertJsonPath('data.0.stops.0.stop_order', 1)
            ->assertJsonPath('data.0.stops.0.is_pickup_point', true)
            ->assertJsonPath('data.0.stops.0.is_drop_point', false)
            ->assertJsonPath('data.0.stops.1.stop_name', 'Benz Circle')
            ->assertJsonPath('data.0.stops.1.stop_order', 2)
            ->assertJsonPath('data.0.stops.1.is_pickup_point', false)
            ->assertJsonPath('data.0.stops.1.is_drop_point', true)
            ->assertJsonPath('data.1.id', $emptyActiveRoute->id)
            ->assertJsonPath('data.1.stops', []);

        $this->assertStringNotContainsString('INA003', $response->getContent());
        $this->assertStringNotContainsString('Inactive Route', $response->getContent());
    }

    public function test_employee_routes_endpoint_is_restricted_to_authenticated_employees(): void
    {
        $employee = $this->createUserWithRole('employee.only@example.com', 'Employee');
        $admin = $this->createUserWithRole('admin.only@example.com', 'Admin');
        $driver = $this->createUserWithRole('driver.only@example.com', 'Driver');

        $this->getJson('/api/v1/employee/routes')
            ->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);

        $this->getJson('/api/v1/employee/routes', $this->bearerHeaders($admin))
            ->assertForbidden();

        $this->getJson('/api/v1/employee/routes', $this->bearerHeaders($driver))
            ->assertForbidden();

        $this->getJson('/api/v1/employee/routes', $this->bearerHeaders($employee))
            ->assertOk();
    }

    public function test_employee_routes_endpoint_eager_loads_stops_without_n_plus_one_queries(): void
    {
        foreach (range(1, 4) as $routeIndex) {
            $route = Route::factory()->create([
                'route_code' => 'RT-EAGER-'.$routeIndex,
                'status' => 'Active',
            ]);

            foreach ([1, 2] as $order) {
                $stop = Stop::factory()->create([
                    'stop_name' => 'Eager Route '.$routeIndex.' Stop '.$order,
                ]);
                RouteStop::create([
                    'route_id' => $route->id,
                    'stop_id' => $stop->id,
                    'stop_order' => $order,
                    'is_pickup_point' => true,
                    'is_drop_point' => true,
                ]);
            }
        }

        $employee = $this->createUserWithRole('employee.eager@example.com', 'Employee');
        $headers = $this->bearerHeaders($employee);

        DB::flushQueryLog();
        DB::enableQueryLog();

        $this->getJson('/api/v1/employee/routes', $headers)
            ->assertOk()
            ->assertJsonCount(4, 'data');

        $queries = collect(DB::getQueryLog())->pluck('query');
        DB::disableQueryLog();

        $routeStopQueries = $queries->filter(
            fn (string $query): bool => str_contains(strtolower($query), 'from "route_stops"')
                || str_contains(strtolower($query), 'from `route_stops`')
        );
        $stopQueries = $queries->filter(
            fn (string $query): bool => str_contains(strtolower($query), 'from "stops"')
                || str_contains(strtolower($query), 'from `stops`')
        );

        $this->assertCount(1, $routeStopQueries);
        $this->assertCount(1, $stopQueries);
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
    private function bearerHeaders(User $user): array
    {
        $this->app['auth']->forgetGuards();

        return [
            'Authorization' => 'Bearer '.$user->createToken('test-token')->plainTextToken,
        ];
    }
}
