<?php

declare(strict_types=1);

namespace Trekso\Practice\Models;

/**
 * Base employee model used only by the Day 05 OOP practice demo.
 *
 * This is deliberately NOT the Laravel application model. It exists to show
 * classes, properties, methods, constructors and access modifiers.
 */
class Employee
{
    private static int $createdCount = 0;

    public function __construct(
        protected string $employeeId,
        protected string $name,
        protected string $department,
        private float $monthlySalary,
    ) {
        self::$createdCount++;
    }

    public function getEmployeeId(): string
    {
        return $this->employeeId;
    }

    public function getName(): string
    {
        return $this->name;
    }

    public function getDepartment(): string
    {
        return $this->department;
    }

    public function getMonthlySalary(): float
    {
        return $this->monthlySalary;
    }

    public function getAnnualSalary(): float
    {
        return round($this->monthlySalary * 12, 2);
    }

    public function getDisplayName(): string
    {
        return "{$this->name} ({$this->employeeId})";
    }

    /**
     * @return array<string, string|float>
     */
    public function getProfile(): array
    {
        return [
            'employee_id' => $this->employeeId,
            'name' => $this->name,
            'department' => $this->department,
            'annual_salary' => $this->getAnnualSalary(),
        ];
    }

    public static function getCreatedCount(): int
    {
        return self::$createdCount;
    }
}
