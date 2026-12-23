<?php

namespace App\Http\Middleware;

use App\Support\ApiResponse;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RoleMiddleware
{
    /**
     * Allow the request only when the authenticated user has one of the required
     * database-assigned roles. Frontend-supplied role values are never trusted.
     */
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        if (! $user) {
            return ApiResponse::error('Unauthenticated.', 401);
        }

        $requiredRoles = collect($roles)
            ->map(fn (string $role): string => strtolower(trim($role)))
            ->filter()
            ->values();

        if ($requiredRoles->isEmpty()) {
            return ApiResponse::error('Forbidden.', 403);
        }

        $assignedRoles = $user->roles()
            ->pluck('roles.name')
            ->map(fn (string $role): string => strtolower($role));

        if ($assignedRoles->isEmpty() || $assignedRoles->intersect($requiredRoles)->isEmpty()) {
            return ApiResponse::error('Forbidden.', 403);
        }

        return $next($request);
    }
}
