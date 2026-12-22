<?php

namespace Tests\Feature\Api\V1;

use App\Models\Trip;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class TripApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_get_all_trips_returns_successful_response(): void
    {
        $trips = Trip::factory()->count(2)->create();

        $response = $this->getJson('/api/v1/trips');

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Trips retrieved successfully.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    '*' => [
                        'id',
                        'route_id',
                        'bus_id',
                        'driver_id',
                        'trip_date',
                        'departure_time',
                        'arrival_time',
                        'status',
                        'created_at',
                        'route' => [
                            'id',
                            'route_name',
                            'route_code',
                            'start_location',
                            'end_location',
                            'estimated_duration',
                            'status',
                        ],
                        'bus' => [
                            'id',
                            'bus_number',
                            'bus_name',
                            'capacity',
                            'bus_type',
                            'status',
                        ],
                        'driver' => [
                            'id',
                            'user_id',
                            'driver_code',
                            'license_number',
                            'license_expiry',
                            'experience_years',
                            'availability_status',
                        ],
                    ],
                ],
            ])
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $trips->first()->id)
            ->assertJsonPath('data.0.route.id', $trips->first()->route_id)
            ->assertJsonPath('data.0.bus.id', $trips->first()->bus_id)
            ->assertJsonPath('data.0.driver.id', $trips->first()->driver_id);

        $this->assertStringNotContainsString('password', $response->getContent());
    }
}
