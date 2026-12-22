<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Employee;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Throwable;

class EmployeeController extends Controller
{
    /**
     * Retrieve all employees with their linked user accounts.
     */
    public function index(): JsonResponse
    {
        $employees = Employee::with('user:id,name,email,phone,status')
            ->orderBy('id')
            ->get();

        return ApiResponse::success('Employees retrieved successfully.', $employees);
    }

    /**
     * Retrieve a single employee with its linked user account.
     */
    public function show(string $id): JsonResponse
    {
        $employee = Employee::with('user:id,name,email,phone,status')->find($id);

        if (! $employee) {
            return ApiResponse::error('Employee not found.', 404);
        }

        return ApiResponse::success('Employee retrieved successfully.', $employee);
    }

    /**
     * Create a user account and linked employee profile in one transaction.
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'name' => ['required', 'string', 'max:100'],
            'email' => ['required', 'string', 'email', 'max:150', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8', 'max:255'],
            'phone' => ['nullable', 'string', 'max:20'],
            'status' => ['nullable', 'string', 'max:20'],
            'employee_code' => ['required', 'string', 'max:50', 'unique:employees,employee_code'],
            'department' => ['nullable', 'string', 'max:100'],
            'designation' => ['nullable', 'string', 'max:100'],
            'office_location' => ['nullable', 'string', 'max:150'],
            'joining_date' => ['nullable', 'date_format:Y-m-d'],
        ]);

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $validated = $validator->validated();

        try {
            $employee = DB::transaction(function () use ($validated): Employee {
                $user = User::create([
                    'name' => $validated['name'],
                    'email' => $validated['email'],
                    'password' => Hash::make($validated['password']),
                    'phone' => $validated['phone'] ?? null,
                    'status' => $validated['status'] ?? 'Active',
                ]);

                return Employee::create([
                    'user_id' => $user->id,
                    'employee_code' => $validated['employee_code'],
                    'department' => $validated['department'] ?? null,
                    'designation' => $validated['designation'] ?? null,
                    'office_location' => $validated['office_location'] ?? null,
                    'joining_date' => $validated['joining_date'] ?? null,
                ]);
            });
        } catch (Throwable $exception) {
            report($exception);

            return ApiResponse::error('Unable to create employee.', 500);
        }

        $employee->load('user:id,name,email,phone,status');

        return ApiResponse::success('Employee created successfully.', $employee, 201);
    }
}
