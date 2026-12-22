<?php

namespace Tests\Feature\Api\V1;

use App\Models\Bus;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class BusApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_get_all_buses_returns_successful_response(): void
    {
        $buses = Bus::factory()->count(2)->create();

        $response = $this->getJson('/api/v1/buses');

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Buses retrieved successfully.',
            ])
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    '*' => [
                        'id',
                        'bus_number',
                        'bus_name',
                        'capacity',
                        'bus_type',
                        'status',
                        'created_at',
                    ],
                ],
            ])
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.id', $buses->first()->id);
    }

    public function test_get_bus_by_existing_id_returns_bus_details(): void
    {
        $bus = Bus::factory()->create([
            'bus_number' => 'TS-API-TEST-01',
            'capacity' => 40,
        ]);

        $response = $this->getJson("/api/v1/buses/{$bus->id}");

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Bus retrieved successfully.',
            ])
            ->assertJsonPath('data.id', $bus->id)
            ->assertJsonPath('data.bus_number', 'TS-API-TEST-01')
            ->assertJsonPath('data.capacity', 40);
    }

    public function test_get_non_existing_bus_returns_not_found_error(): void
    {
        $this->getJson('/api/v1/buses/999999')
            ->assertNotFound()
            ->assertExactJson([
                'success' => false,
                'message' => 'Bus not found.',
                'errors' => null,
                'data' => null,
            ]);
    }
}
