<?php

namespace Tests\Feature\Api\V1;

use App\Models\Role;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\PersonalAccessToken;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    private const PASSWORD = 'Synthetic@12345';

    public function test_login_with_valid_credentials_returns_token_and_safe_user(): void
    {
        $user = $this->createUserWithRole('rahul@example.com', 'Employee');

        $response = $this->postJson('/api/v1/login', [
            'email' => 'rahul@example.com',
            'password' => self::PASSWORD,
        ]);

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Login successful.',
                'data' => [
                    'user' => [
                        'id' => $user->id,
                        'name' => 'Rahul Kumar',
                        'email' => 'rahul@example.com',
                    ],
                    'token_type' => 'Bearer',
                ],
            ])
            ->assertJsonPath('data.user.roles.0.name', 'Employee')
            ->assertJsonMissingPath('data.user.password');

        $token = $response->json('data.access_token');

        $this->assertIsString($token);
        $this->assertNotEmpty($token);
        $this->assertNotNull(PersonalAccessToken::findToken($token));
        $this->assertDatabaseCount('personal_access_tokens', 1);
        $storedTokenHash = \Illuminate\Support\Facades\DB::table('personal_access_tokens')->value('token');
        $this->assertNotSame($token, $storedTokenHash);
        $this->assertSame(64, strlen($storedTokenHash));
        $this->assertStringNotContainsString('password', $response->getContent());
        $this->assertStringNotContainsString(self::PASSWORD, $response->getContent());
        $this->assertStringNotContainsString('$2y$', $response->getContent());
        $this->assertTrue(Hash::check(self::PASSWORD, $user->fresh()->password));
        $this->assertNotSame(self::PASSWORD, $user->fresh()->password);
    }

    public function test_login_with_invalid_password_returns_unauthorized(): void
    {
        $this->createUserWithRole('rahul@example.com', 'Employee');

        $this->postJson('/api/v1/login', [
            'email' => 'rahul@example.com',
            'password' => 'WrongPassword@123',
        ])->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Invalid email or password.',
                'errors' => null,
                'data' => null,
            ]);

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_login_with_non_existent_email_returns_unauthorized(): void
    {
        $this->postJson('/api/v1/login', [
            'email' => 'nobody@example.com',
            'password' => self::PASSWORD,
        ])->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Invalid email or password.',
                'errors' => null,
                'data' => null,
            ]);

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_login_requires_email(): void
    {
        $this->postJson('/api/v1/login', [
            'password' => self::PASSWORD,
        ])->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonValidationErrors(['email'], 'errors');

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_login_requires_password(): void
    {
        $this->postJson('/api/v1/login', [
            'email' => 'rahul@example.com',
        ])->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonValidationErrors(['password'], 'errors');

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_login_rejects_invalid_email_format(): void
    {
        $this->postJson('/api/v1/login', [
            'email' => 'not-an-email',
            'password' => self::PASSWORD,
        ])->assertStatus(422)
            ->assertJson([
                'success' => false,
                'message' => 'Validation failed.',
                'data' => null,
            ])
            ->assertJsonValidationErrors(['email'], 'errors');

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_authenticated_user_can_access_profile(): void
    {
        $user = $this->createUserWithRole('rahul@example.com', 'Employee');
        $token = $user->createToken('test-token')->plainTextToken;

        $response = $this->getJson('/api/v1/profile', [
            'Authorization' => 'Bearer '.$token,
        ]);

        $response->assertOk()
            ->assertJson([
                'success' => true,
                'message' => 'Profile retrieved successfully.',
                'data' => [
                    'id' => $user->id,
                    'name' => 'Rahul Kumar',
                    'email' => 'rahul@example.com',
                ],
            ])
            ->assertJsonPath('data.roles.0.name', 'Employee')
            ->assertJsonMissingPath('data.password');

        $this->assertStringNotContainsString('password', $response->getContent());
        $this->assertStringNotContainsString('$2y$', $response->getContent());
    }

    public function test_unauthenticated_profile_request_returns_unauthorized(): void
    {
        $this->getJson('/api/v1/profile')
            ->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);
    }

    public function test_invalid_token_returns_unauthorized(): void
    {
        $this->getJson('/api/v1/profile', [
            'Authorization' => 'Bearer invalid-token',
        ])->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);
    }

    public function test_logout_revokes_current_token_and_revoked_token_is_rejected(): void
    {
        $this->createUserWithRole('rahul@example.com', 'Employee');

        $loginResponse = $this->postJson('/api/v1/login', [
            'email' => 'rahul@example.com',
            'password' => self::PASSWORD,
        ])->assertOk();

        $token = $loginResponse->json('data.access_token');

        $this->postJson('/api/v1/logout', [], [
            'Authorization' => 'Bearer '.$token,
        ])->assertOk()
            ->assertExactJson([
                'success' => true,
                'message' => 'Logout successful.',
                'data' => null,
            ]);

        $this->assertDatabaseCount('personal_access_tokens', 0);

        // Feature tests share the application instance, so reset the cached guard
        // to simulate a fresh HTTP request with the revoked bearer token.
        $this->app['auth']->forgetGuards();

        $this->getJson('/api/v1/profile', [
            'Authorization' => 'Bearer '.$token,
        ])->assertUnauthorized()
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
                'errors' => null,
                'data' => null,
            ]);
    }

    private function createUserWithRole(string $email, string $roleName): User
    {
        $role = Role::firstOrCreate(
            ['name' => $roleName],
            ['description' => $roleName.' role'],
        );

        $user = User::factory()->create([
            'name' => 'Rahul Kumar',
            'email' => $email,
            'password' => Hash::make(self::PASSWORD),
            'status' => 'Active',
        ]);

        $user->roles()->attach($role->id);

        return $user;
    }
}
