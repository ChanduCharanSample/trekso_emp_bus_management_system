<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BusController;
use App\Http\Controllers\Api\V1\DashboardController;
use App\Http\Controllers\Api\V1\DriverController;
use App\Http\Controllers\Api\V1\EmployeeController;
use App\Http\Controllers\Api\V1\EmployeeProfileController;
use App\Http\Controllers\Api\V1\TripController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');

Route::get('/health', function () {
    return response()->json([
        'status' => 'success',
        'message' => 'Trekso Employee Bus Management API is running',
        'application' => 'Trekso Backend',
    ]);
});

Route::prefix('v1')->name('api.v1.')->group(function () {
    // Day 08 public API endpoints (preserved for backwards compatibility).
    Route::get('/employees', [EmployeeController::class, 'index'])->name('employees.index');
    Route::get('/employees/{id}', [EmployeeController::class, 'show'])->whereNumber('id')->name('employees.show');
    Route::post('/employees', [EmployeeController::class, 'store'])->name('employees.store');

    Route::get('/buses', [BusController::class, 'index'])->name('buses.index');
    Route::get('/buses/{id}', [BusController::class, 'show'])->whereNumber('id')->name('buses.show');

    Route::get('/trips', [TripController::class, 'index'])->name('trips.index');


    // Day 09 authentication endpoints.
    Route::post('/login', [AuthController::class, 'login'])->name('login');

    Route::middleware('auth:sanctum')->group(function () {
        Route::post('/logout', [AuthController::class, 'logout'])->name('logout');
        Route::get('/profile', [AuthController::class, 'profile'])->name('profile');
        Route::get('/employee/profile', [EmployeeProfileController::class, 'show'])
            ->middleware('role:employee')
            ->name('employee.profile.show');
        Route::put('/employee/profile', [EmployeeProfileController::class, 'update'])
            ->middleware('role:employee')
            ->name('employee.profile.update');

        // Role-specific dashboards.
        Route::get('/employee/dashboard', [DashboardController::class, 'employee'])
            ->middleware('role:employee')
            ->name('employee.dashboard');

        Route::get('/driver/dashboard', [DashboardController::class, 'driver'])
            ->middleware('role:driver')
            ->name('driver.dashboard');

        Route::middleware('role:admin')->group(function () {
            Route::get('/admin/dashboard', [DashboardController::class, 'admin'])
                ->name('admin.dashboard');
            Route::get('/admin/employees', [EmployeeController::class, 'index'])
                ->name('admin.employees.index');
            Route::get('/admin/buses', [BusController::class, 'adminIndex'])
                ->name('admin.buses.index');
            Route::get('/admin/buses/{id}', [BusController::class, 'adminShow'])
                ->whereNumber('id')
                ->name('admin.buses.show');
            Route::post('/admin/buses', [BusController::class, 'store'])
                ->name('admin.buses.store');
            Route::put('/admin/buses/{id}', [BusController::class, 'update'])
                ->whereNumber('id')
                ->name('admin.buses.update');
            Route::delete('/admin/buses/{id}', [BusController::class, 'destroy'])
                ->whereNumber('id')
                ->name('admin.buses.destroy');
            Route::post('/admin/buses/{id}/assign-driver', [BusController::class, 'assignDriver'])
                ->whereNumber('id')
                ->name('admin.buses.assign-driver');
            Route::delete('/admin/buses/{id}/assign-driver', [BusController::class, 'unassignDriver'])
                ->whereNumber('id')
                ->name('admin.buses.unassign-driver');

            Route::get('/admin/drivers', [DriverController::class, 'index'])
                ->name('admin.drivers.index');
            Route::get('/admin/drivers/{id}', [DriverController::class, 'show'])
                ->whereNumber('id')
                ->name('admin.drivers.show');
            Route::post('/admin/drivers', [DriverController::class, 'store'])
                ->name('admin.drivers.store');
            Route::put('/admin/drivers/{id}', [DriverController::class, 'update'])
                ->whereNumber('id')
                ->name('admin.drivers.update');
            Route::delete('/admin/drivers/{id}', [DriverController::class, 'destroy'])
                ->whereNumber('id')
                ->name('admin.drivers.destroy');

            Route::get('/admin/trips', [TripController::class, 'index'])
                ->name('admin.trips.index');
        });
    });
});
