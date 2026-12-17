<?php

declare(strict_types=1);

/**
 * TREKSO Day 05 - Task 3: PHP OOP and Namespaces
 *
 * Demonstrates classes, objects, constructors, access modifiers, inheritance,
 * namespaces and the `use` keyword across separate class files.
 *
 * Run with: php php_practices/03_oop_demo.php
 */

require_once __DIR__ . '/src/Models/Employee.php';
require_once __DIR__ . '/src/Models/Driver.php';
require_once __DIR__ . '/src/Services/BusRouteService.php';

use Trekso\Practice\Models\Driver;
use Trekso\Practice\Models\Employee;
use Trekso\Practice\Services\BusRouteService;

echo "=====================================================\n";
echo " TREKSO Day 05 - Task 3: OOP and Namespaces\n";
echo "=====================================================\n\n";

/*
|--------------------------------------------------------------------------
| 1. Classes, objects and constructors
|--------------------------------------------------------------------------
| Each `new` call creates an object and runs the constructor.
*/
$ravi = new Employee('EMP-1042', 'Ravi Kumar', 'Engineering', 52000.00);
$priya = new Employee('EMP-2087', 'Priya Sharma', 'Finance', 48000.00);
$suresh = new Driver('EMP-3001', 'Suresh Reddy', 'Transport', 39000.00, 'TS-2020-88421', 'AP16AB1234');

echo "1. Classes and objects\n";
echo '   ' . $ravi->getDisplayName() . ' | ' . $ravi->getDepartment() . "\n";
echo '   ' . $priya->getDisplayName() . ' | ' . $priya->getDepartment() . "\n";
echo '   ' . $suresh->getDisplayName() . "\n\n";

/*
|--------------------------------------------------------------------------
| 2. Properties and methods
|--------------------------------------------------------------------------
| Public methods expose safe behaviour. The private salary property can only
| be read through getMonthlySalary() / getAnnualSalary().
*/
echo "2. Properties and methods\n";
printf("   Ravi monthly salary: %.2f\n", $ravi->getMonthlySalary());
printf("   Ravi annual salary : %.2f\n", $ravi->getAnnualSalary());
echo '   Ravi profile       : ' . json_encode($ravi->getProfile()) . "\n\n";

/*
|--------------------------------------------------------------------------
| 3. Access modifiers
|--------------------------------------------------------------------------
| public    -> accessible from anywhere
| protected -> accessible inside this class and child classes
| private   -> accessible only inside this class
|
| The following lines would be fatal errors, so they stay commented:
|   $ravi->monthlySalary;  // private property
|   $ravi->department;     // protected property
*/
echo "3. Access modifiers\n";
echo "   private salary is exposed only through getters.\n";
echo '   protected department is read inside Driver::describeAssignment():' . "\n";
echo '     ' . $suresh->describeAssignment('Vijayawada to Hyderabad') . "\n\n";

/*
|--------------------------------------------------------------------------
| 4. Inheritance and method overriding
|--------------------------------------------------------------------------
| Driver extends Employee and overrides getDisplayName(), while still using
| the parent implementation through parent::getDisplayName().
*/
echo "4. Inheritance\n";
echo '   Driver is an Employee? ' . ($suresh instanceof Employee ? 'yes' : 'no') . "\n";
echo '   Driver license       : ' . $suresh->getLicenseNumber() . "\n";
echo '   Driver bus number    : ' . $suresh->getBusNumber() . "\n";
echo '   Overridden name      : ' . $suresh->getDisplayName() . "\n\n";

/*
|--------------------------------------------------------------------------
| 5. Namespaces and the use keyword
|--------------------------------------------------------------------------
| Employee lives in Trekso\Practice\Models, BusRouteService in
| Trekso\Practice\Services. The `use` statements at the top of this file let
| us reference them by their short names.
*/
$routeService = new BusRouteService();
$routeService->assign('Vijayawada to Hyderabad', $suresh);
$routeService->assign('Vijayawada to Hyderabad', $ravi);
$routeService->assign('Vijayawada to Hyderabad', $priya);

$route = 'Vijayawada to Hyderabad';
$driver = $routeService->getDriverForRoute($route);

echo "5. Namespaces and services\n";
echo '   Employee class : ' . Employee::class . "\n";
echo '   Driver class   : ' . Driver::class . "\n";
echo '   Service class  : ' . BusRouteService::class . "\n";
echo '   Route          : ' . $route . "\n";
echo '   Assigned driver: ' . ($driver?->getDisplayName() ?? 'none') . "\n";
echo "   Manifest:\n";
foreach ($routeService->buildManifest($route) as $passenger) {
    echo '     - ' . $passenger . "\n";
}

echo "\n   Static counter (objects created): " . Employee::getCreatedCount() . "\n";

echo "\nTask 3 completed successfully.\n";
