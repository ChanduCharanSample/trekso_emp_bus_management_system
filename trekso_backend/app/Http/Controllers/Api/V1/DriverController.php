<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\BusDriverAssignment;
use App\Models\Driver;
use App\Models\Role;
use App\Models\User;
use App\Support\ApiResponse;
use App\Support\FleetPresenter;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Illuminate\Validation\Rule;
use Throwable;

class DriverController extends Controller
{
    private const AVAILABILITY_STATUSES = [
        'Available',
        'Assigned',
        'On Trip',
        'Leave',
        'Inactive',
    ];

    private const MANUAL_AVAILABILITY_STATUSES = [
        'Available',
        'On Trip',
        'Leave',
        'Inactive',
    ];

    private const UPDATABLE_FIELDS = [
        'driver_code',
        'license_number',
        'license_expiry',
        'experience_years',
        'availability_status',
    ];

    /**
     * Retrieve all drivers with linked user and assigned bus information.
     */
    public function index(): JsonResponse
    {
        $drivers = Driver::with(['user', 'assignment.bus'])
            ->orderBy('id')
            ->get()
            ->map(fn (Driver $driver): array => FleetPresenter::driver($driver))
            ->values()
            ->all();

        return ApiResponse::success('Drivers retrieved successfully.', $drivers);
    }

    /**
     * Retrieve a single driver with linked user and assigned bus information.
     */
    public function show(string $id): JsonResponse
    {
        $driver = Driver::with(['user', 'assignment.bus'])->find($id);

        if (! $driver) {
            return ApiResponse::error('Driver not found.', 404);
        }

        return ApiResponse::success(
            'Driver retrieved successfully.',
            FleetPresenter::driver($driver)
        );
    }

    /**
     * Register a driver profile, either linked to an existing user account or
     * together with a new Driver-role account.
     */
    public function store(Request $request): JsonResponse
    {
        $usingExistingUser = $request->filled('user_id');

        $rules = [
            'driver_code' => ['required', 'string', 'max:50', 'unique:drivers,driver_code'],
            'license_number' => ['required', 'string', 'max:100'],
            'license_expiry' => ['nullable', 'date_format:Y-m-d'],
            'experience_years' => ['nullable', 'integer', 'min:0', 'max:60'],
            'availability_status' => [
                'nullable',
                'string',
                Rule::in(self::MANUAL_AVAILABILITY_STATUSES),
            ],
        ];

        if ($usingExistingUser) {
            $rules['user_id'] = [
                'required',
                'integer',
                'exists:users,id',
                'unique:drivers,user_id',
            ];
        } else {
            $rules['name'] = ['required', 'string', 'max:100'];
            $rules['email'] = ['required', 'string', 'email', 'max:150', 'unique:users,email'];
            $rules['password'] = ['required', 'string', 'min:8', 'max:255'];
            $rules['phone'] = ['nullable', 'string', 'max:20'];
            $rules['status'] = ['nullable', 'string', Rule::in(['Active', 'Inactive'])];
        }

        $validator = Validator::make($request->all(), $rules);

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $validated = $validator->validated();

        try {
            $driver = DB::transaction(function () use ($usingExistingUser, $validated): Driver {
                if ($usingExistingUser) {
                    $user = User::findOrFail($validated['user_id']);
                } else {
                    $user = User::create([
                        'name' => trim($validated['name']),
                        'email' => strtolower(trim($validated['email'])),
                        'password' => Hash::make($validated['password']),
                        'phone' => $this->nullableTrimmed($validated['phone'] ?? null),
                        'status' => $validated['status'] ?? 'Active',
                    ]);

                    $driverRole = Role::whereRaw('LOWER(name) = ?', ['driver'])->first();

                    if ($driverRole) {
                        $user->roles()->syncWithoutDetaching([$driverRole->id]);
                    }
                }

                return Driver::create([
                    'user_id' => $user->id,
                    'driver_code' => trim($validated['driver_code']),
                    'license_number' => trim($validated['license_number']),
                    'license_expiry' => $validated['license_expiry'] ?? null,
                    'experience_years' => $validated['experience_years'] ?? null,
                    'availability_status' => $validated['availability_status'] ?? 'Available',
                ]);
            });
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to create driver.', 500);
        }

        $driver = Driver::with(['user', 'assignment.bus'])->findOrFail($driver->id);

        return ApiResponse::success(
            'Driver created successfully.',
            FleetPresenter::driver($driver),
            201
        );
    }

    /**
     * Update permitted driver profile fields. Linked user credentials and
     * permissions are never modified here.
     */
    public function update(Request $request, string $id): JsonResponse
    {
        $driver = Driver::find($id);

        if (! $driver) {
            return ApiResponse::error('Driver not found.', 404);
        }

        $validator = Validator::make($request->all(), [
            'driver_code' => [
                'sometimes',
                'required',
                'string',
                'max:50',
                Rule::unique('drivers', 'driver_code')->ignore($driver->id),
            ],
            'license_number' => ['sometimes', 'required', 'string', 'max:100'],
            'license_expiry' => ['sometimes', 'nullable', 'date_format:Y-m-d'],
            'experience_years' => ['sometimes', 'nullable', 'integer', 'min:0', 'max:60'],
            'availability_status' => [
                'sometimes',
                'required',
                'string',
                Rule::in(self::AVAILABILITY_STATUSES),
            ],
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
            $result = DB::transaction(function () use ($id, $validated): array {
                $driver = Driver::whereKey($id)->lockForUpdate()->first();

                if (! $driver) {
                    return ['status' => 404, 'message' => 'Driver not found.'];
                }

                $assignment = BusDriverAssignment::where('driver_id', $driver->id)
                    ->lockForUpdate()
                    ->first();

                $requestedStatus = $validated['availability_status'] ?? null;

                if ($requestedStatus === 'Assigned' && ! $assignment) {
                    return [
                        'status' => 422,
                        'errors' => [
                            'availability_status' => [
                                'Assigned status is managed by bus assignment.',
                            ],
                        ],
                    ];
                }

                $newStatus = $requestedStatus ?? $driver->availability_status;

                if ($assignment && $requestedStatus !== null && $requestedStatus !== 'Assigned') {
                    $assignment->delete();
                    $assignment = null;
                }

                $attributes = $validated;
                unset($attributes['availability_status']);

                if (array_key_exists('driver_code', $attributes)) {
                    $attributes['driver_code'] = trim($attributes['driver_code']);
                }
                if (array_key_exists('license_number', $attributes)) {
                    $attributes['license_number'] = trim($attributes['license_number']);
                }

                $driver->fill($attributes);
                $driver->availability_status = $newStatus;
                $driver->save();

                return ['status' => 200, 'driver' => $driver];
            }, 3);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to update driver.', 500);
        }

        if ($result['status'] === 422) {
            return ApiResponse::validationError($result['errors']);
        }

        if ($result['status'] !== 200) {
            return ApiResponse::error($result['message'], $result['status']);
        }

        $updatedDriver = Driver::with(['user', 'assignment.bus'])->findOrFail($result['driver']->id);

        return ApiResponse::success(
            'Driver updated successfully.',
            FleetPresenter::driver($updatedDriver)
        );
    }

    /**
     * Permanently delete a driver profile when no trip or assignment depends
     * on it. The linked user account and roles are left untouched.
     */
    public function destroy(string $id): JsonResponse
    {
        try {
            $result = DB::transaction(function () use ($id): array {
                $driver = Driver::whereKey($id)->lockForUpdate()->first();

                if (! $driver) {
                    return ['status' => 404, 'message' => 'Driver not found.'];
                }

                if ($driver->trips()->exists()) {
                    return [
                        'status' => 409,
                        'message' => 'Driver cannot be deleted because they have associated trips. Deactivate the driver instead.',
                    ];
                }

                if (
                    BusDriverAssignment::where('driver_id', $driver->id)
                        ->lockForUpdate()
                        ->exists()
                ) {
                    return [
                        'status' => 409,
                        'message' => 'Driver cannot be deleted while assigned to a bus. Remove the assignment first.',
                    ];
                }

                $driver->delete();

                return ['status' => 200, 'message' => 'Driver deleted successfully.'];
            }, 3);
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to delete driver.', 500);
        }

        if ($result['status'] !== 200) {
            return ApiResponse::error($result['message'], $result['status']);
        }

        return ApiResponse::success($result['message'], null);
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
