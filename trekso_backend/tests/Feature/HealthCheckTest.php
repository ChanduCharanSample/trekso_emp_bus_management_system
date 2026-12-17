<?php

namespace Tests\Feature;

use Tests\TestCase;

class HealthCheckTest extends TestCase
{
    public function test_health_endpoint_returns_success_payload(): void
    {
        $response = $this->getJson('/api/health');

        $response
            ->assertOk()
            ->assertJsonStructure(['status', 'message', 'application'])
            ->assertJson([
                'status' => 'success',
                'message' => 'Trekso Employee Bus Management API is running',
                'application' => 'Trekso Backend',
            ]);
    }

    public function test_health_endpoint_does_not_expose_sensitive_configuration(): void
    {
        $response = $this->getJson('/api/health');

        $this->assertSame(
            ['status', 'message', 'application'],
            array_keys($response->json())
        );

        $payload = $response->getContent();

        $this->assertStringNotContainsString('APP_KEY', $payload);
        $this->assertStringNotContainsString('DB_PASSWORD', $payload);
    }
}
