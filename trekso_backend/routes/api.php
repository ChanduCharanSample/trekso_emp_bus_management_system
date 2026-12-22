<?php

use App\Http\Controllers\Api\V1\BusController;
use App\Http\Controllers\Api\V1\EmployeeController;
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
    Route::get('/employees', [EmployeeController::class, 'index'])->name('employees.index');
    Route::get('/employees/{id}', [EmployeeController::class, 'show'])->whereNumber('id')->name('employees.show');
    Route::post('/employees', [EmployeeController::class, 'store'])->name('employees.store');

    Route::get('/buses', [BusController::class, 'index'])->name('buses.index');
    Route::get('/buses/{id}', [BusController::class, 'show'])->whereNumber('id')->name('buses.show');

    Route::get('/trips', [TripController::class, 'index'])->name('trips.index');
});
