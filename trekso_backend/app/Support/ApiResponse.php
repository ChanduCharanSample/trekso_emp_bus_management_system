<?php

namespace App\Support;

use Illuminate\Contracts\Support\MessageBag;
use Illuminate\Http\JsonResponse;

class ApiResponse
{
    /**
     * Build a successful API response.
     */
    public static function success(string $message, mixed $data = null, int $status = 200): JsonResponse
    {
        return response()->json([
            'success' => true,
            'message' => $message,
            'data' => $data,
        ], $status);
    }

    /**
     * Build an error API response.
     */
    public static function error(string $message, int $status, MessageBag|array|null $errors = null): JsonResponse
    {
        return response()->json([
            'success' => false,
            'message' => $message,
            'errors' => $errors,
            'data' => null,
        ], $status);
    }

    /**
     * Build a validation failure API response.
     */
    public static function validationError(MessageBag|array $errors): JsonResponse
    {
        return self::error('Validation failed.', 422, $errors);
    }
}
