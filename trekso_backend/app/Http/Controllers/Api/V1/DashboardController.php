<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Bus;
use App\Models\Driver;
use App\Models\Employee;
use App\Models\Trip;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    /**
     * Return the employee dashboard for an authenticated employee.
     */
    public function employee(Request $request): JsonResponse
    {
        $user = $request->user()->load(['roles:id,name', 'employee']);
        $employee = $user->employee;

        return ApiResponse::success('Employee dashboard retrieved successfully.', [
            'user' => $this->userPayload($user),
            'employee' => $employee ? [
                'id' => $employee->id,
                'employee_code' => $employee->employee_code,
                'department' => $employee->department,
                'designation' => $employee->designation,
                'office_location' => $employee->office_location,
                'joining_date' => $employee->joining_date?->format('Y-m-d'),
            ] : null,
            'scheduled_trips_count' => Trip::where('status', 'Scheduled')->count(),
        ]);
    }

    /**
     * Return the driver dashboard for an authenticated driver.
     */
    public function driver(Request $request): JsonResponse
    {
        $user = $request->user()->load(['roles:id,name', 'driver']);
        $driver = $user->driver;

        return ApiResponse::success('Driver dashboard retrieved successfully.', [
            'user' => $this->userPayload($user),
            'driver' => $driver ? [
                'id' => $driver->id,
                'driver_code' => $driver->driver_code,
                'license_number' => $driver->license_number,
                'license_expiry' => $driver->license_expiry?->format('Y-m-d'),
                'experience_years' => $driver->experience_years,
                'availability_status' => $driver->availability_status,
            ] : null,
            'assigned_trips_count' => $driver ? $driver->trips()->count() : 0,
        ]);
    }

    /**
     * Return the administrator dashboard with summary counts.
     */
    public function admin(Request $request): JsonResponse
    {
        $user = $request->user()->load('roles:id,name');

        return ApiResponse::success('Admin dashboard retrieved successfully.', [
            'user' => $this->userPayload($user),
            'counts' => [
                'employees' => Employee::count(),
                'drivers' => Driver::count(),
                'buses' => Bus::count(),
                'trips' => Trip::count(),
            ],
        ]);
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
