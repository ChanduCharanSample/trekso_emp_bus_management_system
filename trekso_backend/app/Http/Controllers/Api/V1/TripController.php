<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Trip;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class TripController extends Controller
{
    /**
     * Retrieve all trips with their route, bus and driver details.
     */
    public function index(): JsonResponse
    {
        $trips = Trip::with(['route', 'bus', 'driver'])
            ->orderBy('id')
            ->get();

        return ApiResponse::success('Trips retrieved successfully.', $trips);
    }
}
