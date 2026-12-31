<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Route;
use App\Support\ApiResponse;
use App\Support\RoutePresenter;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use Throwable;

class RouteController extends Controller
{
    private const STATUSES = ['Active', 'Inactive'];

    private const UPDATABLE_FIELDS = [
        'route_name',
        'route_code',
        'start_location',
        'end_location',
        'description',
        'estimated_duration',
        'status',
    ];

    /**
     * Retrieve all routes with their ordered stops and summary counts.
     */
    public function index(): JsonResponse
    {
        $routes = Route::with(['routeStops.stop'])
            ->withCount('trips')
            ->orderBy('id')
            ->get()
            ->map(fn (Route $route): array => RoutePresenter::adminRoute($route))
            ->values()
            ->all();

        return ApiResponse::success('Routes retrieved successfully.', $routes);
    }

    /**
     * Retrieve a single route with its ordered stops.
     */
    public function show(string $id): JsonResponse
    {
        $route = Route::with(['routeStops.stop'])
            ->withCount('trips')
            ->find($id);

        if (! $route) {
            return ApiResponse::error('Route not found.', 404);
        }

        return ApiResponse::success(
            'Route retrieved successfully.',
            RoutePresenter::adminRoute($route)
        );
    }

    /**
     * Create a new route.
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'route_name' => ['required', 'string', 'max:100'],
            'route_code' => ['required', 'string', 'max:50'],
            'start_location' => ['required', 'string', 'max:150'],
            'end_location' => ['required', 'string', 'max:150'],
            'description' => ['nullable', 'string', 'max:1000'],
            'estimated_duration' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'status' => ['nullable', 'string', Rule::in(['Active', 'Inactive', 'active', 'inactive'])],
        ]);

        $validator->after(function ($validator) use ($request): void {
            $code = $request->input('route_code');
            if (! is_string($code) || trim($code) === '') {
                return;
            }

            $normalized = strtoupper(trim($code));
            $exists = Route::whereRaw('LOWER(route_code) = ?', [strtolower($normalized)])->exists();

            if ($exists) {
                $validator->errors()->add('route_code', 'The route code has already been taken.');
            }
        });

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $validated = $validator->validated();

        try {
            $route = DB::transaction(function () use ($validated): Route {
                return Route::create([
                    'route_name' => trim($validated['route_name']),
                    'route_code' => strtoupper(trim($validated['route_code'])),
                    'start_location' => trim($validated['start_location']),
                    'end_location' => trim($validated['end_location']),
                    'description' => $this->nullableTrimmed($validated['description'] ?? null),
                    'estimated_duration' => $validated['estimated_duration'] ?? null,
                    'status' => $this->normalizeStatus($validated['status'] ?? 'Active'),
                ]);
            });
        } catch (QueryException $exception) {
            report($exception);

            if ($this->isUniqueViolation($exception)) {
                return ApiResponse::error('A route with this route code already exists.', 409);
            }

            return ApiResponse::error('Unable to create route.', 500);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to create route.', 500);
        }

        $route = Route::with(['routeStops.stop'])->withCount('trips')->findOrFail($route->id);

        return ApiResponse::success(
            'Route created successfully.',
            RoutePresenter::adminRoute($route),
            201
        );
    }

    /**
     * Update an existing route.
     */
    public function update(Request $request, string $id): JsonResponse
    {
        $route = Route::find($id);

        if (! $route) {
            return ApiResponse::error('Route not found.', 404);
        }

        $validator = Validator::make($request->all(), [
            'route_name' => ['sometimes', 'required', 'string', 'max:100'],
            'route_code' => ['sometimes', 'required', 'string', 'max:50'],
            'start_location' => ['sometimes', 'required', 'string', 'max:150'],
            'end_location' => ['sometimes', 'required', 'string', 'max:150'],
            'description' => ['sometimes', 'nullable', 'string', 'max:1000'],
            'estimated_duration' => ['sometimes', 'nullable', 'integer', 'min:1', 'max:10000'],
            'status' => ['sometimes', 'required', 'string', Rule::in(['Active', 'Inactive', 'active', 'inactive'])],
        ]);

        $validator->after(function ($validator) use ($request, $route): void {
            foreach (array_diff(array_keys($request->all()), self::UPDATABLE_FIELDS) as $field) {
                $validator->errors()->add($field, 'This field cannot be updated.');
            }

            $code = $request->input('route_code');
            if (! is_string($code) || trim($code) === '') {
                return;
            }

            $normalized = strtoupper(trim($code));
            $exists = Route::whereRaw('LOWER(route_code) = ?', [strtolower($normalized)])
                ->where('id', '!=', $route->id)
                ->exists();

            if ($exists) {
                $validator->errors()->add('route_code', 'The route code has already been taken.');
            }
        });

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $validated = $validator->validated();

        try {
            $updatedRoute = DB::transaction(function () use ($id, $validated): ?Route {
                $route = Route::whereKey($id)->lockForUpdate()->first();

                if (! $route) {
                    return null;
                }

                if (array_key_exists('route_name', $validated)) {
                    $validated['route_name'] = trim($validated['route_name']);
                }
                if (array_key_exists('route_code', $validated)) {
                    $validated['route_code'] = strtoupper(trim($validated['route_code']));
                }
                if (array_key_exists('start_location', $validated)) {
                    $validated['start_location'] = trim($validated['start_location']);
                }
                if (array_key_exists('end_location', $validated)) {
                    $validated['end_location'] = trim($validated['end_location']);
                }
                if (array_key_exists('description', $validated)) {
                    $validated['description'] = $this->nullableTrimmed($validated['description']);
                }
                if (array_key_exists('status', $validated)) {
                    $validated['status'] = $this->normalizeStatus($validated['status']);
                }

                $route->fill($validated);
                $route->save();

                return $route;
            }, 3);
        } catch (QueryException $exception) {
            report($exception);

            if ($this->isUniqueViolation($exception)) {
                return ApiResponse::error('A route with this route code already exists.', 409);
            }

            return ApiResponse::error('Unable to update route.', 500);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to update route.', 500);
        }

        if (! $updatedRoute) {
            return ApiResponse::error('Route not found.', 404);
        }

        $updatedRoute = Route::with(['routeStops.stop'])
            ->withCount('trips')
            ->findOrFail($updatedRoute->id);

        return ApiResponse::success(
            'Route updated successfully.',
            RoutePresenter::adminRoute($updatedRoute)
        );
    }

    /**
     * Activate or deactivate a route without altering trips or stop history.
     */
    public function updateStatus(Request $request, string $id): JsonResponse
    {
        $route = Route::find($id);

        if (! $route) {
            return ApiResponse::error('Route not found.', 404);
        }

        $validator = Validator::make($request->all(), [
            'status' => ['required', 'string', Rule::in(['Active', 'Inactive', 'active', 'inactive'])],
        ]);

        $validator->after(function ($validator) use ($request): void {
            foreach (array_diff(array_keys($request->all()), ['status']) as $field) {
                $validator->errors()->add($field, 'This field cannot be updated.');
            }
        });

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $status = $this->normalizeStatus($validator->validated()['status']);

        try {
            $updatedRoute = DB::transaction(function () use ($id, $status): ?Route {
                $route = Route::whereKey($id)->lockForUpdate()->first();

                if (! $route) {
                    return null;
                }

                $route->status = $status;
                $route->save();

                return $route;
            }, 3);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to update route status.', 500);
        }

        if (! $updatedRoute) {
            return ApiResponse::error('Route not found.', 404);
        }

        $updatedRoute = Route::with(['routeStops.stop'])
            ->withCount('trips')
            ->findOrFail($updatedRoute->id);

        return ApiResponse::success(
            $status === 'Active'
                ? 'Route activated successfully.'
                : 'Route deactivated successfully.',
            RoutePresenter::adminRoute($updatedRoute)
        );
    }

    private function nullableTrimmed(?string $value): ?string
    {
        if ($value === null) {
            return null;
        }

        $trimmed = trim($value);

        return $trimmed === '' ? null : $trimmed;
    }

    private function normalizeStatus(string $status): string
    {
        return ucfirst(strtolower(trim($status)));
    }

    private function isUniqueViolation(QueryException $exception): bool
    {
        $sqlState = (string) $exception->getCode();
        $message = strtolower($exception->getMessage());

        return $sqlState === '23000'
            || str_contains($message, 'duplicate entry')
            || str_contains($message, 'unique constraint');
    }
}
