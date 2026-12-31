<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Route;
use App\Support\ApiResponse;
use App\Support\RoutePresenter;
use Illuminate\Http\JsonResponse;

class EmployeeRouteController extends Controller
{
    /**
     * Retrieve active routes with their ordered stops for employees.
     */
    public function index(): JsonResponse
    {
        $routes = Route::query()
            ->whereRaw('LOWER(status) = ?', ['active'])
            ->with(['routeStops.stop'])
            ->orderBy('id')
            ->get()
            ->map(fn (Route $route): array => RoutePresenter::employeeRoute($route))
            ->values()
            ->all();

        return ApiResponse::success('Available routes fetched successfully', $routes);
    }
}
