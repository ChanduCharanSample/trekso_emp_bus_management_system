<?php

namespace App\Support;

use App\Models\Route;
use App\Models\RouteStop;

class RoutePresenter
{
    /**
     * Build the admin route payload with ordered stops and summary counts.
     *
     * @return array<string, mixed>
     */
    public static function adminRoute(Route $route): array
    {
        $route->loadMissing(['routeStops.stop']);

        $routeStops = $route->routeStops
            ->sortBy(fn (RouteStop $routeStop): array => [
                (int) $routeStop->stop_order,
                (int) $routeStop->id,
            ])
            ->values();

        $tripsCount = $route->trips_count !== null
            ? (int) $route->trips_count
            : $route->trips()->count();

        return [
            'id' => (int) $route->id,
            'route_name' => $route->route_name,
            'route_code' => $route->route_code,
            'start_location' => $route->start_location,
            'end_location' => $route->end_location,
            'description' => $route->description,
            'estimated_duration' => $route->estimated_duration === null
                ? null
                : (int) $route->estimated_duration,
            'status' => $route->status,
            'stops_count' => $routeStops->count(),
            'trips_count' => $tripsCount,
            'stops' => $routeStops
                ->map(fn (RouteStop $routeStop): array => self::routeStop($routeStop))
                ->all(),
        ];
    }

    /**
     * Build the admin route-stop payload using the route_stops + stops join.
     *
     * @return array<string, mixed>
     */
    public static function routeStop(RouteStop $routeStop): array
    {
        $routeStop->loadMissing('stop');
        $stop = $routeStop->stop;

        return [
            'id' => (int) $stop->id,
            'route_stop_id' => (int) $routeStop->id,
            'stop_id' => (int) $stop->id,
            'stop_name' => $stop->stop_name,
            'address' => $stop->address,
            'stop_order' => (int) $routeStop->stop_order,
            'arrival_time' => $routeStop->arrival_time,
            'is_pickup_point' => (bool) $routeStop->is_pickup_point,
            'is_drop_point' => (bool) $routeStop->is_drop_point,
            'status' => $stop->status,
        ];
    }

    /**
     * Build the employee-facing route payload with ordered stops only.
     *
     * @return array<string, mixed>
     */
    public static function employeeRoute(Route $route): array
    {
        $route->loadMissing(['routeStops.stop']);

        $routeStops = $route->routeStops
            ->sortBy(fn (RouteStop $routeStop): array => [
                (int) $routeStop->stop_order,
                (int) $routeStop->id,
            ])
            ->values();

        return [
            'id' => (int) $route->id,
            'route_name' => $route->route_name,
            'route_code' => $route->route_code,
            'start_location' => $route->start_location,
            'end_location' => $route->end_location,
            'description' => $route->description,
            'status' => strtolower((string) $route->status),
            'stops' => $routeStops
                ->map(function (RouteStop $routeStop): array {
                    $stop = $routeStop->stop;

                    return [
                        'id' => (int) $stop->id,
                        'stop_id' => (int) $stop->id,
                        'stop_name' => $stop->stop_name,
                        'address' => $stop->address,
                        'stop_order' => (int) $routeStop->stop_order,
                        'is_pickup_point' => (bool) $routeStop->is_pickup_point,
                        'is_drop_point' => (bool) $routeStop->is_drop_point,
                    ];
                })
                ->all(),
        ];
    }
}
