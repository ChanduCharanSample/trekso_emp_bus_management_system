<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Bus;
use App\Models\BusDriverAssignment;
use App\Models\Driver;
use App\Support\ApiResponse;
use App\Support\FleetPresenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use Throwable;

class BusController extends Controller
{
    private const STATUSES = ['Active', 'Maintenance', 'Inactive'];

    private const UPDATABLE_FIELDS = [
        'bus_number',
        'bus_name',
        'capacity',
        'bus_type',
        'status',
    ];

    /**
     * Retrieve all buses (Day 08 public endpoint, preserved unchanged).
     */
    public function index(): JsonResponse
    {
        $buses = Bus::orderBy('id')->get();

        return ApiResponse::success('Buses retrieved successfully.', $buses);
    }

    /**
     * Retrieve a single bus (Day 08 public endpoint, preserved unchanged).
     */
    public function show(string $id): JsonResponse
    {
        $bus = Bus::find($id);

        if (! $bus) {
            return ApiResponse::error('Bus not found.', 404);
        }

        return ApiResponse::success('Bus retrieved successfully.', $bus);
    }

    /**
     * Retrieve all buses with assigned driver information for administrators.
     */
    public function adminIndex(): JsonResponse
    {
        $buses = Bus::with('assignment.driver.user')
            ->orderBy('id')
            ->get()
            ->map(fn (Bus $bus): array => FleetPresenter::bus($bus))
            ->values()
            ->all();

        return ApiResponse::success('Buses retrieved successfully.', $buses);
    }

    /**
     * Retrieve a single bus with assigned driver information for administrators.
     */
    public function adminShow(string $id): JsonResponse
    {
        $bus = Bus::with('assignment.driver.user')->find($id);

        if (! $bus) {
            return ApiResponse::error('Bus not found.', 404);
        }

        return ApiResponse::success(
            'Bus retrieved successfully.',
            FleetPresenter::bus($bus)
        );
    }

    /**
     * Register a new bus.
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'bus_number' => ['required', 'string', 'max:50', 'unique:buses,bus_number'],
            'bus_name' => ['nullable', 'string', 'max:100'],
            'capacity' => ['required', 'integer', 'min:1'],
            'bus_type' => ['nullable', 'string', 'max:50'],
            'status' => ['nullable', 'string', Rule::in(self::STATUSES)],
        ]);

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $validated = $validator->validated();

        try {
            $bus = Bus::create([
                'bus_number' => trim($validated['bus_number']),
                'bus_name' => $this->nullableTrimmed($validated['bus_name'] ?? null),
                'capacity' => (int) $validated['capacity'],
                'bus_type' => $this->nullableTrimmed($validated['bus_type'] ?? null),
                'status' => $validated['status'] ?? 'Active',
            ]);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to create bus.', 500);
        }

        $bus = Bus::with('assignment.driver.user')->findOrFail($bus->id);

        return ApiResponse::success(
            'Bus created successfully.',
            FleetPresenter::bus($bus),
            201
        );
    }

    /**
     * Update an existing bus. Deactivating a bus releases its active assignment.
     */
    public function update(Request $request, string $id): JsonResponse
    {
        $bus = Bus::find($id);

        if (! $bus) {
            return ApiResponse::error('Bus not found.', 404);
        }

        $validator = Validator::make($request->all(), [
            'bus_number' => [
                'sometimes',
                'required',
                'string',
                'max:50',
                Rule::unique('buses', 'bus_number')->ignore($bus->id),
            ],
            'bus_name' => ['sometimes', 'nullable', 'string', 'max:100'],
            'capacity' => ['sometimes', 'required', 'integer', 'min:1'],
            'bus_type' => ['sometimes', 'nullable', 'string', 'max:50'],
            'status' => ['sometimes', 'required', 'string', Rule::in(self::STATUSES)],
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
            $updatedBus = DB::transaction(function () use ($id, $validated): ?Bus {
                $bus = Bus::whereKey($id)->lockForUpdate()->first();

                if (! $bus) {
                    return null;
                }

                if (array_key_exists('bus_number', $validated)) {
                    $validated['bus_number'] = trim($validated['bus_number']);
                }
                if (array_key_exists('bus_name', $validated)) {
                    $validated['bus_name'] = $this->nullableTrimmed($validated['bus_name']);
                }
                if (array_key_exists('bus_type', $validated)) {
                    $validated['bus_type'] = $this->nullableTrimmed($validated['bus_type']);
                }

                $bus->fill($validated);
                $bus->save();

                if (
                    array_key_exists('status', $validated)
                    && strcasecmp($validated['status'], 'Active') !== 0
                ) {
                    $assignment = BusDriverAssignment::where('bus_id', $bus->id)
                        ->lockForUpdate()
                        ->first();

                    if ($assignment) {
                        $driver = Driver::whereKey($assignment->driver_id)
                            ->lockForUpdate()
                            ->first();

                        $assignment->delete();

                        if (
                            $driver
                            && strcasecmp($driver->availability_status ?? '', 'Assigned') === 0
                        ) {
                            $driver->availability_status = 'Available';
                            $driver->save();
                        }
                    }
                }

                return $bus;
            });
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to update bus.', 500);
        }

        if (! $updatedBus) {
            return ApiResponse::error('Bus not found.', 404);
        }

        $updatedBus = Bus::with('assignment.driver.user')->findOrFail($updatedBus->id);

        return ApiResponse::success(
            'Bus updated successfully.',
            FleetPresenter::bus($updatedBus)
        );
    }

    /**
     * Permanently delete a bus only when no trips or assignment depend on it.
     */
    public function destroy(string $id): JsonResponse
    {
        try {
            $result = DB::transaction(function () use ($id): array {
                $bus = Bus::whereKey($id)->lockForUpdate()->first();

                if (! $bus) {
                    return ['status' => 404, 'message' => 'Bus not found.'];
                }

                if ($bus->trips()->exists()) {
                    return [
                        'status' => 409,
                        'message' => 'Bus cannot be deleted because it has associated trips. Deactivate the bus instead.',
                    ];
                }

                if (
                    BusDriverAssignment::where('bus_id', $bus->id)
                        ->lockForUpdate()
                        ->exists()
                ) {
                    return [
                        'status' => 409,
                        'message' => 'Bus cannot be deleted while a driver is assigned. Remove the assignment first.',
                    ];
                }

                $bus->delete();

                return ['status' => 200, 'message' => 'Bus deleted successfully.'];
            });
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to delete bus.', 500);
        }

        if ($result['status'] !== 200) {
            return ApiResponse::error($result['message'], $result['status']);
        }

        return ApiResponse::success($result['message'], null);
    }

    /**
     * Assign an available driver to an active bus, replacing any current driver.
     */
    public function assignDriver(Request $request, string $id): JsonResponse
    {
        $bus = Bus::find($id);

        if (! $bus) {
            return ApiResponse::error('Bus not found.', 404);
        }

        $validator = Validator::make($request->all(), [
            'driver_id' => ['required', 'integer', 'exists:drivers,id'],
        ]);

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $driverId = (int) $validator->validated()['driver_id'];

        try {
            $result = DB::transaction(function () use ($id, $driverId): array {
                $bus = Bus::whereKey($id)->lockForUpdate()->first();

                if (! $bus) {
                    return ['status' => 404, 'message' => 'Bus not found.'];
                }

                if (strcasecmp($bus->status ?? '', 'Active') !== 0) {
                    return [
                        'status' => 409,
                        'message' => 'Only active buses can receive a driver assignment.',
                    ];
                }

                $driver = Driver::whereKey($driverId)->lockForUpdate()->first();

                if (! $driver) {
                    return ['status' => 404, 'message' => 'Driver not found.'];
                }

                $busAssignment = BusDriverAssignment::where('bus_id', $bus->id)
                    ->lockForUpdate()
                    ->first();

                if (
                    $busAssignment
                    && (int) $busAssignment->driver_id === (int) $driver->id
                ) {
                    return [
                        'status' => 409,
                        'message' => 'Driver is already assigned to this bus.',
                    ];
                }

                $driverAssignment = BusDriverAssignment::where('driver_id', $driver->id)
                    ->lockForUpdate()
                    ->first();

                if ($driverAssignment) {
                    return [
                        'status' => 409,
                        'message' => 'Driver is already assigned to another bus.',
                    ];
                }

                if (strcasecmp($driver->availability_status ?? '', 'Available') !== 0) {
                    return [
                        'status' => 409,
                        'message' => 'Only available drivers can be assigned.',
                    ];
                }

                if ($busAssignment) {
                    $previousDriver = Driver::whereKey($busAssignment->driver_id)
                        ->lockForUpdate()
                        ->first();

                    $busAssignment->delete();

                    if (
                        $previousDriver
                        && strcasecmp($previousDriver->availability_status ?? '', 'Assigned') === 0
                    ) {
                        $previousDriver->availability_status = 'Available';
                        $previousDriver->save();
                    }
                }

                BusDriverAssignment::create([
                    'bus_id' => $bus->id,
                    'driver_id' => $driver->id,
                ]);

                $driver->availability_status = 'Assigned';
                $driver->save();

                return ['status' => 200, 'bus' => $bus];
            }, 3);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to assign driver.', 500);
        }

        if ($result['status'] !== 200) {
            return ApiResponse::error($result['message'], $result['status']);
        }

        $bus = Bus::with('assignment.driver.user')->findOrFail($result['bus']->id);

        return ApiResponse::success(
            'Driver assigned successfully.',
            FleetPresenter::bus($bus)
        );
    }

    /**
     * Remove the current driver assignment from a bus without touching trips.
     */
    public function unassignDriver(string $id): JsonResponse
    {
        try {
            $result = DB::transaction(function () use ($id): array {
                $bus = Bus::whereKey($id)->lockForUpdate()->first();

                if (! $bus) {
                    return ['status' => 404, 'message' => 'Bus not found.'];
                }

                $assignment = BusDriverAssignment::where('bus_id', $bus->id)
                    ->lockForUpdate()
                    ->first();

                if (! $assignment) {
                    return [
                        'status' => 404,
                        'message' => 'No driver is assigned to this bus.',
                    ];
                }

                $driver = Driver::whereKey($assignment->driver_id)
                    ->lockForUpdate()
                    ->first();

                $assignment->delete();

                if (
                    $driver
                    && strcasecmp($driver->availability_status ?? '', 'Assigned') === 0
                ) {
                    $driver->availability_status = 'Available';
                    $driver->save();
                }

                return ['status' => 200, 'bus' => $bus];
            }, 3);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to remove driver assignment.', 500);
        }

        if ($result['status'] !== 200) {
            return ApiResponse::error($result['message'], $result['status']);
        }

        $bus = Bus::with('assignment.driver.user')->findOrFail($result['bus']->id);

        return ApiResponse::success(
            'Driver assignment removed successfully.',
            FleetPresenter::bus($bus)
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
}
