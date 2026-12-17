<?php

declare(strict_types=1);

/**
 * TREKSO Day 05 - Task 1: PHP Fundamentals
 *
 * Practice script only. This file is intentionally kept outside app/ so it can
 * never be mixed with the Laravel production business logic.
 *
 * Run with: php php_practices/01_php_fundamentals.php
 */

echo "=====================================================\n";
echo " TREKSO Day 05 - Task 1: PHP Fundamentals\n";
echo "=====================================================\n\n";

/*
|--------------------------------------------------------------------------
| 1. Variables and constants
|--------------------------------------------------------------------------
| A variable starts with $ and can change at runtime. A constant is defined
| once and should never change (company name, shift start hour, etc.).
*/
$employeeName = 'Ravi Kumar';
$employeeId = 'EMP-1042';

const COMPANY_NAME = 'Trekso Private Limited';
define('SHIFT_START_HOUR', 7);

echo "1. Variables and constants\n";
echo "   Employee : {$employeeName} ({$employeeId})\n";
echo '   Company  : ' . COMPANY_NAME . "\n";
echo '   Shift    : ' . SHIFT_START_HOUR . ":30 AM\n\n";

/*
|--------------------------------------------------------------------------
| 2. Data types
|--------------------------------------------------------------------------
*/
$routeName = 'Vijayawada to Hyderabad';   // string
$seatNumber = 12;                         // integer
$ticketPrice = 249.50;                    // float
$isTripActive = true;                     // boolean
$routeStops = ['Benz Circle', 'Gollapudi', 'Suryapet']; // array
$driverNotes = null;                      // null

echo "2. Data types\n";
printf("   string  : %s (%s)\n", $routeName, gettype($routeName));
printf("   integer : %d (%s)\n", $seatNumber, gettype($seatNumber));
printf("   float   : %.2f (%s)\n", $ticketPrice, gettype($ticketPrice));
printf("   boolean : %s (%s)\n", $isTripActive ? 'true' : 'false', gettype($isTripActive));
printf("   array   : %d stops (%s)\n", count($routeStops), gettype($routeStops));
printf("   null    : %s (%s)\n\n", $driverNotes === null ? 'null' : 'set', gettype($driverNotes));

/*
|--------------------------------------------------------------------------
| 3. Operators
|--------------------------------------------------------------------------
*/
$totalSeats = 40;
$occupiedSeats = 27;
$availableSeats = $totalSeats - $occupiedSeats;
$revenue = $occupiedSeats * $ticketPrice;
$occupancyPercent = ($occupiedSeats / $totalSeats) * 100;

echo "3. Operators\n";
echo "   Arithmetic  : {$totalSeats} - {$occupiedSeats} = {$availableSeats} available seats\n";
printf("   Revenue     : %d seats x %.2f = %.2f\n", $occupiedSeats, $ticketPrice, $revenue);
printf("   Occupancy   : %.1f%%\n", $occupancyPercent);
echo '   Comparison  : bus is full? ' . ($occupiedSeats >= $totalSeats ? 'yes' : 'no') . "\n";
echo '   Logical     : trip ready? ' . ($isTripActive && $availableSeats > 0 ? 'yes' : 'no') . "\n";
echo '   Null coalescing: ' . ($driverNotes ?? 'No driver notes recorded') . "\n\n";

/*
|--------------------------------------------------------------------------
| 4. Conditional statements (if / else if / else)
|--------------------------------------------------------------------------
*/
echo "4. Conditional statements\n";
if ($occupancyPercent >= 90) {
    $loadStatus = 'Almost full';
} elseif ($occupancyPercent >= 60) {
    $loadStatus = 'Healthy occupancy';
} elseif ($occupancyPercent > 0) {
    $loadStatus = 'Low occupancy';
} else {
    $loadStatus = 'Bus is empty';
}

echo "   Occupancy status: {$loadStatus}\n\n";

/*
|--------------------------------------------------------------------------
| 5. Loops (for / while / foreach)
|--------------------------------------------------------------------------
*/
echo "5. Loops\n";
echo "   for loop - seat numbers 1 to 5:\n";
for ($seat = 1; $seat <= 5; $seat++) {
    echo "     Seat {$seat}\n";
}

echo "   while loop - boarding countdown:\n";
$boardingCountdown = 3;
while ($boardingCountdown > 0) {
    echo "     Boarding in {$boardingCountdown}...\n";
    $boardingCountdown--;
}

echo "   foreach loop - route stops:\n";
foreach ($routeStops as $index => $stop) {
    echo '     Stop ' . ($index + 1) . ": {$stop}\n";
}
echo "\n";

/*
|--------------------------------------------------------------------------
| 6. Basic error handling
|--------------------------------------------------------------------------
| Invalid input is rejected with an exception and the caller decides how to
| recover. This keeps the calculation function honest and predictable.
*/
function calculateOccupancyRate(int $occupied, int $capacity): float
{
    if ($capacity <= 0) {
        throw new InvalidArgumentException('Bus capacity must be greater than zero.');
    }

    if ($occupied < 0) {
        throw new InvalidArgumentException('Occupied seats cannot be negative.');
    }

    if ($occupied > $capacity) {
        throw new InvalidArgumentException('Occupied seats cannot exceed bus capacity.');
    }

    return round(($occupied / $capacity) * 100, 2);
}

echo "6. Basic error handling\n";

$testCases = [
    ['occupied' => 27, 'capacity' => 40],
    ['occupied' => 42, 'capacity' => 40],
    ['occupied' => 5, 'capacity' => 0],
];

foreach ($testCases as $case) {
    try {
        $rate = calculateOccupancyRate($case['occupied'], $case['capacity']);
        echo "   {$case['occupied']}/{$case['capacity']} seats => {$rate}%\n";
    } catch (InvalidArgumentException $exception) {
        echo '   Invalid input: ' . $exception->getMessage() . "\n";
    } finally {
        echo "   Check finished.\n";
    }
}

echo "\nTask 1 completed successfully.\n";
