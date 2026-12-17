<?php

declare(strict_types=1);

/**
 * TREKSO Day 05 - Task 2: PHP Arrays and Functions
 *
 * Practice script only. Kept outside app/ so it cannot affect the Laravel
 * application code.
 *
 * Run with: php php_practices/02_arrays_and_functions.php
 */

echo "=====================================================\n";
echo " TREKSO Day 05 - Task 2: Arrays and Functions\n";
echo "=====================================================\n\n";

/*
|--------------------------------------------------------------------------
| 1. Indexed arrays
|--------------------------------------------------------------------------
*/
$employeeNames = ['Ravi Kumar', 'Priya Sharma', 'Arjun Reddy', 'Sneha Rao'];

echo "1. Indexed array\n";
foreach ($employeeNames as $index => $name) {
    echo '   [' . $index . '] ' . $name . "\n";
}
echo '   Total employees: ' . count($employeeNames) . "\n\n";

/*
|--------------------------------------------------------------------------
| 2. Associative arrays
|--------------------------------------------------------------------------
*/
$employee = [
    'employee_id' => 'EMP-1042',
    'name' => 'Ravi Kumar',
    'department' => 'Engineering',
    'bus_number' => 'AP16AB1234',
    'seat_number' => 12,
    'pickup_point' => 'Benz Circle, Vijayawada',
];

echo "2. Associative array\n";
foreach ($employee as $key => $value) {
    echo "   {$key}: {$value}\n";
}
echo '   Pickup point via key: ' . $employee['pickup_point'] . "\n\n";

/*
|--------------------------------------------------------------------------
| 3. Multidimensional arrays
|--------------------------------------------------------------------------
| A route contains stops, and every stop has a name and a pickup time.
*/
$routes = [
    [
        'route' => 'Vijayawada to Hyderabad',
        'bus_number' => 'AP16AB1234',
        'capacity' => 40,
        'occupied_seats' => 27,
        'stops' => [
            ['name' => 'Benz Circle', 'time' => '07:30'],
            ['name' => 'Gollapudi', 'time' => '07:50'],
            ['name' => 'Suryapet', 'time' => '10:10'],
        ],
    ],
    [
        'route' => 'Guntur to Hyderabad',
        'bus_number' => 'AP16CD5678',
        'capacity' => 32,
        'occupied_seats' => 30,
        'stops' => [
            ['name' => 'Lakshmipuram', 'time' => '07:15'],
            ['name' => 'Nalgonda', 'time' => '09:30'],
        ],
    ],
    [
        'route' => 'Vijayawada to Visakhapatnam',
        'bus_number' => 'AP16EF9012',
        'capacity' => 45,
        'occupied_seats' => 18,
        'stops' => [
            ['name' => 'Benz Circle', 'time' => '06:45'],
            ['name' => 'Eluru', 'time' => '08:00'],
            ['name' => 'Rajahmundry', 'time' => '10:15'],
        ],
    ],
];

echo "3. Multidimensional array\n";
foreach ($routes as $route) {
    $stopNames = array_map(
        static fn(array $stop): string => $stop['name'] . ' (' . $stop['time'] . ')',
        $route['stops']
    );
    echo "   {$route['route']} | Bus {$route['bus_number']}\n";
    echo '     Stops: ' . implode(' -> ', $stopNames) . "\n";
}
echo "\n";

/*
|--------------------------------------------------------------------------
| 4. Array operations
|--------------------------------------------------------------------------
*/
$occupiedSeats = array_column($routes, 'occupied_seats');
$busNumbers = array_column($routes, 'bus_number');

echo "4. Array operations\n";
echo '   array_column (occupied seats): ' . implode(', ', $occupiedSeats) . "\n";
echo '   array_sum (total passengers): ' . array_sum($occupiedSeats) . "\n";
echo '   max / min passengers: ' . max($occupiedSeats) . ' / ' . min($occupiedSeats) . "\n";
echo '   in_array (AP16CD5678): ' . (in_array('AP16CD5678', $busNumbers, true) ? 'yes' : 'no') . "\n";

$sortedRoutes = $routes;
usort(
    $sortedRoutes,
    static fn(array $a, array $b): int => $b['occupied_seats'] <=> $a['occupied_seats']
);
echo '   usort (busiest route first): ' . $sortedRoutes[0]['route'] . "\n";

$fullRoutes = array_filter(
    $routes,
    static fn(array $route): bool => $route['occupied_seats'] >= 30
);
echo '   array_filter (routes with 30+ passengers): ' . count($fullRoutes) . "\n";

$mergedBusNumbers = array_merge($busNumbers, ['AP16GH3456']);
echo '   array_merge (fleet + new bus): ' . implode(', ', $mergedBusNumbers) . "\n";

$uniqueStops = array_values(
    array_unique(
        array_merge(...array_map(static fn(array $route): array => array_column($route['stops'], 'name'), $routes))
    )
);
echo '   array_unique stops: ' . implode(', ', $uniqueStops) . "\n\n";

/*
|--------------------------------------------------------------------------
| 5. Functions, parameters and return values
|--------------------------------------------------------------------------
*/
function calculateOccupancy(int $occupiedSeats, int $capacity): float
{
    if ($capacity <= 0) {
        throw new InvalidArgumentException('Capacity must be greater than zero.');
    }

    return round(($occupiedSeats / $capacity) * 100, 1);
}

function formatEmployeeLabel(string $name, string $employeeId, string $prefix = 'Employee'): string
{
    return "{$prefix}: {$name} ({$employeeId})";
}

function isSeatAvailable(array $route, int $requestedSeat): bool
{
    return $requestedSeat > 0 && $requestedSeat <= $route['capacity'];
}

echo "5. Functions and return values\n";
echo '   ' . formatEmployeeLabel('Ravi Kumar', 'EMP-1042') . "\n";
echo '   ' . formatEmployeeLabel('Suresh Reddy', 'EMP-2001', 'Driver') . "\n";
printf(
    "   Occupancy for %s: %.1f%%\n",
    $routes[0]['route'],
    calculateOccupancy($routes[0]['occupied_seats'], $routes[0]['capacity'])
);
echo '   Seat 12 available on first route: ' . (isSeatAvailable($routes[0], 12) ? 'yes' : 'no') . "\n";
echo '   Seat 99 available on first route: ' . (isSeatAvailable($routes[0], 99) ? 'yes' : 'no') . "\n\n";

/*
|--------------------------------------------------------------------------
| 6. Variable scope
|--------------------------------------------------------------------------
| Function variables are local. To read a global you must pass it in (or use
| the global keyword, which is discouraged). Static variables keep state
| between calls, which is useful for counters.
*/
$companyName = 'Trekso Private Limited';

function describeCompany(string $companyName): string
{
    // $companyName here is the local parameter, not the global variable.
    return "Company: {$companyName}";
}

function nextTicketNumber(): int
{
    static $ticketNumber = 1000;

    return ++$ticketNumber;
}

echo "6. Variable scope\n";
echo '   ' . describeCompany($companyName) . "\n";
echo '   Global still intact: ' . $companyName . "\n";
echo '   Static counter: ' . nextTicketNumber() . ', ' . nextTicketNumber() . ', ' . nextTicketNumber() . "\n\n";

/*
|--------------------------------------------------------------------------
| 7. Reusable functions
|--------------------------------------------------------------------------
| Small, focused functions can be composed to build a route report without
| repeating logic in every place that needs it.
*/
function buildRouteReport(array $routes): array
{
    return array_map(
        static function (array $route): array {
            return [
                'route' => $route['route'],
                'bus_number' => $route['bus_number'],
                'occupancy' => calculateOccupancy($route['occupied_seats'], $route['capacity']),
                'seats_left' => $route['capacity'] - $route['occupied_seats'],
            ];
        },
        $routes
    );
}

function findBusiestRoute(array $report): ?array
{
    if ($report === []) {
        return null;
    }

    usort($report, static fn(array $a, array $b): int => $b['occupancy'] <=> $a['occupancy']);

    return $report[0];
}

$report = buildRouteReport($routes);
$busiestRoute = findBusiestRoute($report);

echo "7. Reusable functions\n";
foreach ($report as $row) {
    printf(
        "   %-35s Bus %-12s Occupancy %5.1f%% | Seats left: %d\n",
        $row['route'],
        $row['bus_number'],
        $row['occupancy'],
        $row['seats_left']
    );
}

if ($busiestRoute !== null) {
    echo "   Busiest route: {$busiestRoute['route']} ({$busiestRoute['occupancy']}%)\n";
}

echo "\nTask 2 completed successfully.\n";
