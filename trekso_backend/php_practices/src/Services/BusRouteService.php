<?php

declare(strict_types=1);

namespace Trekso\Practice\Services;

use Trekso\Practice\Models\Driver;
use Trekso\Practice\Models\Employee;

/**
 * Small in-memory service that groups employees by bus route. It shows how the
 * `use` keyword imports classes from another namespace.
 */
class BusRouteService
{
    /** @var array<string, list<Employee>> */
    private array $assignments = [];

    public function assign(string $route, Employee $employee): void
    {
        $this->assignments[$route][] = $employee;
    }

    /**
     * @return array<string, list<Employee>>
     */
    public function getAssignments(): array
    {
        return $this->assignments;
    }

    /**
     * @return list<Employee>
     */
    public function getEmployeesForRoute(string $route): array
    {
        return $this->assignments[$route] ?? [];
    }

    public function getDriverForRoute(string $route): ?Driver
    {
        foreach ($this->getEmployeesForRoute($route) as $employee) {
            if ($employee instanceof Driver) {
                return $employee;
            }
        }

        return null;
    }

    /**
     * @return list<string>
     */
    public function buildManifest(string $route): array
    {
        return array_map(
            static fn (Employee $employee): string => $employee->getDisplayName(),
            $this->getEmployeesForRoute($route)
        );
    }
}
