<?php

declare(strict_types=1);

namespace Trekso\Practice\Models;

/**
 * Driver is a specialised Employee. It demonstrates basic inheritance and how
 * a child class can use protected members from its parent.
 */
class Driver extends Employee
{
    public function __construct(
        string $employeeId,
        string $name,
        string $department,
        float $monthlySalary,
        private string $licenseNumber,
        private string $busNumber,
    ) {
        parent::__construct($employeeId, $name, $department, $monthlySalary);
    }

    public function getLicenseNumber(): string
    {
        return $this->licenseNumber;
    }

    public function getBusNumber(): string
    {
        return $this->busNumber;
    }

    public function getDisplayName(): string
    {
        return parent::getDisplayName() . " - Driver of bus {$this->busNumber}";
    }

    /**
     * $department is protected, so the child class can read it directly.
     */
    public function describeAssignment(string $route): string
    {
        return "{$this->name} from {$this->department} drives bus {$this->busNumber} on the {$route} route.";
    }
}
