<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Bus;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class BusController extends Controller
{
    /**
     * Retrieve all buses.
     */
    public function index(): JsonResponse
    {
        $buses = Bus::orderBy('id')->get();

        return ApiResponse::success('Buses retrieved successfully.', $buses);
    }

    /**
     * Retrieve a single bus.
     */
    public function show(string $id): JsonResponse
    {
        $bus = Bus::find($id);

        if (! $bus) {
            return ApiResponse::error('Bus not found.', 404);
        }

        return ApiResponse::success('Bus retrieved successfully.', $bus);
    }
}
