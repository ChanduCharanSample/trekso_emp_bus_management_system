<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Laravel\Sanctum\PersonalAccessToken;

class AuthController extends Controller
{
    /**
     * Authenticate a user and issue a Sanctum bearer token.
     */
    public function login(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => ['required', 'string', 'email', 'max:150'],
            'password' => ['required', 'string', 'max:255'],
        ]);

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $validated = $validator->validated();
        $email = strtolower(trim($validated['email']));
        $user = User::where('email', $email)->first();

        if (! $user || ! Hash::check($validated['password'], $user->password)) {
            return ApiResponse::error('Invalid email or password.', 401);
        }

        $user->load('roles:id,name');

        return ApiResponse::success('Login successful.', [
            'user' => $this->userPayload($user),
            'access_token' => $user->createToken('api-v1')->plainTextToken,
            'token_type' => 'Bearer',
        ]);
    }

    /**
     * Revoke the bearer token used for the current request.
     */
    public function logout(Request $request): JsonResponse
    {
        $currentToken = $request->user()->currentAccessToken();

        if ($currentToken instanceof PersonalAccessToken) {
            $currentToken->delete();
        }

        return ApiResponse::success('Logout successful.', null);
    }

    /**
     * Return the authenticated user's safe profile information.
     */
    public function profile(Request $request): JsonResponse
    {
        $user = $request->user()->load('roles:id,name');

        return ApiResponse::success('Profile retrieved successfully.', $this->userPayload($user));
    }

    /**
     * Build a safe user payload without password or sensitive attributes.
     *
     * @return array<string, mixed>
     */
    private function userPayload(User $user): array
    {
        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'status' => $user->status,
            'roles' => $user->roles
                ->map(fn ($role): array => [
                    'id' => $role->id,
                    'name' => $role->name,
                ])
                ->values()
                ->all(),
        ];
    }
}
