<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\BoardingRecord;
use App\Models\Booking;
use App\Models\Route;
use App\Models\RouteStop;
use App\Models\Stop;
use App\Support\ApiResponse;
use App\Support\RoutePresenter;
use Illuminate\Database\QueryException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Throwable;

class RouteStopController extends Controller
{
    private const UPDATABLE_FIELDS = [
        'stop_name',
        'address',
        'stop_order',
        'is_pickup_point',
        'is_drop_point',
    ];

    /**
     * Retrieve stops for a route in ascending sequence.
     */
    public function index(string $id): JsonResponse
    {
        $route = Route::find($id);

        if (! $route) {
            return ApiResponse::error('Route not found.', 404);
        }

        $routeStops = RouteStop::with('stop')
            ->where('route_id', $route->id)
            ->orderBy('stop_order')
            ->orderBy('id')
            ->get()
            ->map(fn (RouteStop $routeStop): array => RoutePresenter::routeStop($routeStop))
            ->values()
            ->all();

        return ApiResponse::success('Route stops retrieved successfully.', $routeStops);
    }

    /**
     * Add a stop to a route. An existing stop can be attached with stop_id, or
     * a new stop can be created from stop_name and address.
     */
    public function store(Request $request, string $id): JsonResponse
    {
        $route = Route::find($id);

        if (! $route) {
            return ApiResponse::error('Route not found.', 404);
        }

        $validator = Validator::make($request->all(), [
            'stop_id' => ['nullable', 'integer', 'exists:stops,id'],
            'stop_name' => ['required_without:stop_id', 'nullable', 'string', 'max:150'],
            'address' => ['required_without:stop_id', 'nullable', 'string', 'max:255'],
            'stop_order' => ['nullable', 'integer', 'min:1'],
            'is_pickup_point' => ['sometimes', 'boolean'],
            'is_drop_point' => ['sometimes', 'boolean'],
        ]);

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $validated = $validator->validated();

        try {
            $result = DB::transaction(function () use ($id, $validated): array {
                $route = Route::whereKey($id)->lockForUpdate()->first();

                if (! $route) {
                    return ['status' => 404, 'message' => 'Route not found.'];
                }

                $stop = null;
                $field = 'stop_id';

                if (! empty($validated['stop_id'])) {
                    $stop = Stop::whereKey($validated['stop_id'])->lockForUpdate()->first();

                    if (! $stop) {
                        return [
                            'status' => 422,
                            'field' => 'stop_id',
                            'message' => 'The selected stop does not exist.',
                        ];
                    }
                } else {
                    $field = 'stop_name';
                    $stopName = trim($validated['stop_name']);
                    $address = trim($validated['address']);

                    $stop = Stop::whereRaw('LOWER(stop_name) = ?', [mb_strtolower($stopName)])
                        ->lockForUpdate()
                        ->first();

                    if (! $stop) {
                        $stop = Stop::create([
                            'stop_name' => $stopName,
                            'address' => $address,
                            'status' => 'Active',
                        ]);
                    }
                }

                $alreadyAttached = RouteStop::where('route_id', $route->id)
                    ->where('stop_id', $stop->id)
                    ->exists();

                if ($alreadyAttached) {
                    return [
                        'status' => 422,
                        'field' => $field,
                        'message' => 'This stop is already added to this route.',
                    ];
                }

                $duplicateName = RouteStop::where('route_id', $route->id)
                    ->whereHas('stop', function ($query) use ($stop): void {
                        $query->whereRaw('LOWER(stop_name) = ?', [mb_strtolower($stop->stop_name)]);
                    })
                    ->exists();

                if ($duplicateName) {
                    return [
                        'status' => 422,
                        'field' => $field,
                        'message' => 'A stop with this name is already added to this route.',
                    ];
                }

                $existingOrders = RouteStop::where('route_id', $route->id)
                    ->pluck('stop_order')
                    ->map(fn ($order): int => (int) $order)
                    ->all();

                $nextOrder = $existingOrders === [] ? 1 : max($existingOrders) + 1;

                if (array_key_exists('stop_order', $validated) && $validated['stop_order'] !== null) {
                    $requestedOrder = (int) $validated['stop_order'];

                    if (in_array($requestedOrder, $existingOrders, true)) {
                        return [
                            'status' => 422,
                            'field' => 'stop_order',
                            'message' => 'The stop order has already been taken on this route.',
                        ];
                    }

                    if ($requestedOrder !== $nextOrder) {
                        return [
                            'status' => 422,
                            'field' => 'stop_order',
                            'message' => 'Stop order must be the next sequential position ('.$nextOrder.').',
                        ];
                    }
                }

                $routeStop = RouteStop::create([
                    'route_id' => $route->id,
                    'stop_id' => $stop->id,
                    'stop_order' => $nextOrder,
                    'is_pickup_point' => array_key_exists('is_pickup_point', $validated)
                        ? (bool) $validated['is_pickup_point']
                        : true,
                    'is_drop_point' => array_key_exists('is_drop_point', $validated)
                        ? (bool) $validated['is_drop_point']
                        : true,
                ]);

                return ['status' => 201, 'route_stop_id' => $routeStop->id];
            }, 3);
        } catch (QueryException $exception) {
            report($exception);

            if ($this->isUniqueViolation($exception)) {
                return ApiResponse::error(
                    'This stop is already added to this route or the stop order conflicts with another stop.',
                    409
                );
            }

            return ApiResponse::error('Unable to add stop to route.', 500);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to add stop to route.', 500);
        }

        if ($result['status'] === 422) {
            return ApiResponse::error(
                'Validation failed.',
                422,
                [$result['field'] => [$result['message']]]
            );
        }

        if ($result['status'] !== 201) {
            return ApiResponse::error($result['message'], $result['status']);
        }

        $routeStop = RouteStop::with('stop')->findOrFail($result['route_stop_id']);

        return ApiResponse::success(
            'Stop added to route successfully.',
            RoutePresenter::routeStop($routeStop),
            201
        );
    }

    /**
     * Update stop details, sequence and pickup/drop availability for a route.
     */
    public function update(Request $request, string $id, string $stopId): JsonResponse
    {
        $route = Route::find($id);

        if (! $route) {
            return ApiResponse::error('Route not found.', 404);
        }

        $routeStop = RouteStop::where('route_id', $route->id)
            ->where('stop_id', $stopId)
            ->first();

        if (! $routeStop) {
            return ApiResponse::error('Stop not found on this route.', 404);
        }

        $validator = Validator::make($request->all(), [
            'stop_name' => ['sometimes', 'required', 'string', 'max:150'],
            'address' => ['sometimes', 'required', 'string', 'max:255'],
            'stop_order' => ['sometimes', 'required', 'integer', 'min:1'],
            'is_pickup_point' => ['sometimes', 'required', 'boolean'],
            'is_drop_point' => ['sometimes', 'required', 'boolean'],
        ]);

        $validator->after(function ($validator) use ($request): void {
            foreach (array_diff(array_keys($request->all()), self::UPDATABLE_FIELDS) as $field) {
                $validator->errors()->add($field, 'This field cannot be updated.');
            }
        });

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $validated = $validator->validated();

        try {
            $result = DB::transaction(function () use ($route, $stopId, $validated): array {
                $lockedRoute = Route::whereKey($route->id)->lockForUpdate()->first();

                if (! $lockedRoute) {
                    return ['status' => 404, 'message' => 'Route not found.'];
                }

                $routeStop = RouteStop::where('route_id', $lockedRoute->id)
                    ->where('stop_id', $stopId)
                    ->lockForUpdate()
                    ->first();

                if (! $routeStop) {
                    return ['status' => 404, 'message' => 'Stop not found on this route.'];
                }

                $stop = Stop::whereKey($routeStop->stop_id)->lockForUpdate()->first();

                if (! $stop) {
                    return ['status' => 404, 'message' => 'Stop not found.'];
                }

                if (array_key_exists('stop_name', $validated)) {
                    $stopName = trim($validated['stop_name']);

                    $duplicateName = RouteStop::where('route_id', $lockedRoute->id)
                        ->where('id', '!=', $routeStop->id)
                        ->whereHas('stop', function ($query) use ($stopName): void {
                            $query->whereRaw('LOWER(stop_name) = ?', [mb_strtolower($stopName)]);
                        })
                        ->exists();

                    if ($duplicateName) {
                        return [
                            'status' => 422,
                            'field' => 'stop_name',
                            'message' => 'A stop with this name already exists on this route.',
                        ];
                    }

                    $stop->stop_name = $stopName;
                }

                if (array_key_exists('address', $validated)) {
                    $stop->address = trim($validated['address']);
                }

                $stop->save();

                if (array_key_exists('is_pickup_point', $validated)) {
                    $routeStop->is_pickup_point = (bool) $validated['is_pickup_point'];
                }

                if (array_key_exists('is_drop_point', $validated)) {
                    $routeStop->is_drop_point = (bool) $validated['is_drop_point'];
                }

                $routeStop->save();

                if (array_key_exists('stop_order', $validated)) {
                    $ordered = RouteStop::where('route_id', $lockedRoute->id)
                        ->orderBy('stop_order')
                        ->orderBy('id')
                        ->lockForUpdate()
                        ->get();

                    $count = $ordered->count();
                    $requestedOrder = (int) $validated['stop_order'];

                    if ($requestedOrder < 1 || $requestedOrder > $count) {
                        return [
                            'status' => 422,
                            'field' => 'stop_order',
                            'message' => 'Stop order must be between 1 and '.$count.'.',
                        ];
                    }

                    $currentOrder = (int) $routeStop->stop_order;

                    if ($requestedOrder !== $currentOrder) {
                        $orderedIds = $ordered
                            ->pluck('id')
                            ->map(fn ($orderedId): int => (int) $orderedId)
                            ->reject(fn (int $orderedId): bool => $orderedId === (int) $routeStop->id)
                            ->values()
                            ->all();

                        array_splice($orderedIds, $requestedOrder - 1, 0, [(int) $routeStop->id]);

                        $this->resequence($lockedRoute->id, $orderedIds);
                    }
                }

                return ['status' => 200];
            }, 3);
        } catch (QueryException $exception) {
            report($exception);

            if ($this->isUniqueViolation($exception)) {
                return ApiResponse::error(
                    'Unable to update the route stop because of a sequence or stop conflict.',
                    409
                );
            }

            return ApiResponse::error('Unable to update route stop.', 500);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to update route stop.', 500);
        }

        if ($result['status'] === 422) {
            return ApiResponse::error(
                'Validation failed.',
                422,
                [$result['field'] => [$result['message']]]
            );
        }

        if ($result['status'] !== 200) {
            return ApiResponse::error($result['message'], $result['status']);
        }

        $routeStop = RouteStop::with('stop')
            ->where('route_id', $route->id)
            ->where('stop_id', $stopId)
            ->firstOrFail();

        return ApiResponse::success(
            'Stop updated successfully.',
            RoutePresenter::routeStop($routeStop)
        );
    }

    /**
     * Safely remove a stop from a route. The master stop record is preserved
     * and stops referenced by historical bookings cannot be removed.
     */
    public function destroy(string $id, string $stopId): JsonResponse
    {
        $route = Route::find($id);

        if (! $route) {
            return ApiResponse::error('Route not found.', 404);
        }

        try {
            $result = DB::transaction(function () use ($route, $stopId): array {
                $lockedRoute = Route::whereKey($route->id)->lockForUpdate()->first();

                if (! $lockedRoute) {
                    return ['status' => 404, 'message' => 'Route not found.'];
                }

                $routeStop = RouteStop::where('route_id', $lockedRoute->id)
                    ->where('stop_id', $stopId)
                    ->lockForUpdate()
                    ->first();

                if (! $routeStop) {
                    return ['status' => 404, 'message' => 'Stop not found on this route.'];
                }

                $bookingReference = Booking::query()
                    ->where(function ($query) use ($stopId): void {
                        $query->where('pickup_stop_id', $stopId)
                            ->orWhere('drop_stop_id', $stopId);
                    })
                    ->whereHas('trip', function ($query) use ($lockedRoute): void {
                        $query->where('route_id', $lockedRoute->id);
                    })
                    ->exists();

                $boardingReference = BoardingRecord::query()
                    ->where(function ($query) use ($stopId): void {
                        $query->where('boarding_stop_id', $stopId)
                            ->orWhere('drop_stop_id', $stopId);
                    })
                    ->whereHas('booking.trip', function ($query) use ($lockedRoute): void {
                        $query->where('route_id', $lockedRoute->id);
                    })
                    ->exists();

                if ($bookingReference || $boardingReference) {
                    return [
                        'status' => 409,
                        'message' => 'Stop cannot be removed because it is referenced by existing bookings or boarding records on this route. Mark it as unavailable for pickup and drop instead.',
                    ];
                }

                $routeStop->delete();

                $remainingIds = RouteStop::where('route_id', $lockedRoute->id)
                    ->orderBy('stop_order')
                    ->orderBy('id')
                    ->lockForUpdate()
                    ->pluck('id')
                    ->map(fn ($orderedId): int => (int) $orderedId)
                    ->all();

                $this->resequence($lockedRoute->id, $remainingIds);

                return ['status' => 200, 'message' => 'Stop removed from route successfully.'];
            }, 3);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to remove stop from route.', 500);
        }

        if ($result['status'] !== 200) {
            return ApiResponse::error($result['message'], $result['status']);
        }

        return ApiResponse::success($result['message'], null);
    }

    /**
     * Reassign contiguous 1..N stop_order values using a temporary positive
     * offset so the unique (route_id, stop_order) index is never violated.
     *
     * @param  array<int, int>  $orderedIds
     */
    private function resequence(int $routeId, array $orderedIds): void
    {
        if ($orderedIds === []) {
            return;
        }

        $maxOrder = (int) RouteStop::where('route_id', $routeId)->max('stop_order');
        $temporaryBase = $maxOrder + 1000000;

        foreach ($orderedIds as $index => $routeStopId) {
            RouteStop::whereKey($routeStopId)->update([
                'stop_order' => $temporaryBase + $index + 1,
            ]);
        }

        foreach ($orderedIds as $index => $routeStopId) {
            RouteStop::whereKey($routeStopId)->update([
                'stop_order' => $index + 1,
            ]);
        }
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
