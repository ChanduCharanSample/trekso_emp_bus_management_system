<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Employee;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class EmployeeProfileController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();
        $employee = $user->employee;

        if (! $employee) {
            return ApiResponse::error('Employee profile not found.', 404);
        }

        return ApiResponse::success(
            'Employee profile retrieved successfully.',
            $this->profileData($employee, $user)
        );
    }

    public function update(Request $request): JsonResponse
    {
        $user = $request->user();
        $employee = $user->employee;

        if (! $employee) {
            return ApiResponse::error('Employee profile not found.', 404);
        }

        $validator = Validator::make($request->all(), [
            'phone' => ['present', 'nullable', 'string', 'max:20', 'regex:/^[+]?[0-9][0-9 ()-]*$/'],
        ]);

        $validator->after(function ($validator) use ($request) {
            foreach (array_diff(array_keys($request->all()), ['phone']) as $field) {
                $validator->errors()->add($field, 'This field cannot be updated.');
            }
        });

        if ($validator->fails()) {
            return ApiResponse::validationError($validator->errors());
        }

        $user->phone = $validator->validated()['phone'];
        $user->save();

        return ApiResponse::success(
            'Employee profile updated successfully.',
            $this->profileData($employee, $user)
        );
    }

    private function profileData(Employee $employee, User $user): array
    {
        return [
            'id' => $employee->id,
            'employee_code' => $employee->employee_code,
            'name' => $user->name,
            'email' => $user->email,
            'phone' => $user->phone,
            'department' => $employee->department,
            'designation' => $employee->designation,
            'office_location' => $employee->office_location,
            'joining_date' => $employee->joining_date?->format('Y-m-d'),
        ];
    }
}
